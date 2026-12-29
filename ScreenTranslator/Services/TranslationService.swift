import Foundation

enum TranslationError: LocalizedError {
    case missingApiKey
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .missingApiKey:
            return "Chưa nhập Gemini API Key trong phần Cài đặt."
        case .invalidResponse:
            return "Không đọc được phản hồi từ dịch vụ dịch."
        case .apiError(let msg):
            return msg
        }
    }
}

enum TranslationService {
    static func translateBlocks(_ blocks: [TextBlock], settings: AppSettings = .shared) async throws -> [TextBlock] {
        guard !blocks.isEmpty else { return [] }

        switch settings.engine {
        case .googleFree:
            return await translateWithGoogleFree(blocks)
        case .gemini:
            let key = settings.geminiApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if key.isEmpty {
                return await translateWithGoogleFree(blocks)
            }
            do {
                return try await translateWithGemini(
                    blocks,
                    apiKey: key,
                    model: settings.geminiModel.trimmingCharacters(in: .whitespacesAndNewlines),
                    comicMode: settings.comicMode
                )
            } catch {
                return await translateWithGoogleFree(blocks)
            }
        }
    }

    private static func translateWithGoogleFree(_ blocks: [TextBlock]) async -> [TextBlock] {
        var result = blocks
        await withTaskGroup(of: (Int, String).self) { group in
            for (idx, block) in blocks.enumerated() {
                group.addTask {
                    let translated = (try? await translateSingleGoogle(block.originalText)) ?? block.originalText
                    return (idx, translated)
                }
            }
            for await (idx, translated) in group {
                result[idx].translatedText = translated
            }
        }
        return result
    }

    static func translateSingleGoogle(_ text: String) async throws -> String {
        guard var components = URLComponents(string: "https://translate.googleapis.com/translate_a/single") else {
            throw TranslationError.invalidResponse
        }
        components.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "en"),
            URLQueryItem(name: "tl", value: "vi"),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: text)
        ]

        guard let url = components.url else { throw TranslationError.invalidResponse }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw TranslationError.invalidResponse
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [Any],
              let sentences = json.first as? [Any] else {
            throw TranslationError.invalidResponse
        }

        var parts: [String] = []
        for sentence in sentences {
            if let arr = sentence as? [Any], let translatedPart = arr.first as? String {
                parts.append(translatedPart)
            }
        }

        let joined = parts.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        return joined.isEmpty ? text : joined
    }

    static func translateWithGemini(
        _ blocks: [TextBlock],
        apiKey: String,
        model: String,
        comicMode: Bool
    ) async throws -> [TextBlock] {
        let resolvedModel = model.isEmpty ? "gemini-2.5-flash" : model
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(resolvedModel):generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else {
            throw TranslationError.invalidResponse
        }

        let inputTexts = blocks.map { $0.originalText }
        let inputJSONData = try JSONSerialization.data(withJSONObject: inputTexts, options: [])
        let inputJSONString = String(data: inputJSONData, encoding: .utf8) ?? "[]"

        let styleHint = comicMode
            ? "Đây là lời thoại truyện tranh (manga/comic/manhwa). Hãy dịch ngắn gọn, tự nhiên như hội thoại người thật, giữ đúng sắc thái tiếng lóng, cảm thán và ngữ cảnh giữa các khung thoại liên tiếp."
            : "Hãy dịch chính xác, rõ nghĩa và tự nhiên sang tiếng Việt."

        let prompt = """
        Bạn là dịch giả Anh - Việt chuyên nghiệp. \(styleHint)
        Dịch từng phần tử trong mảng JSON sau sang tiếng Việt.
        CHỈ trả về một mảng JSON gồm các chuỗi đã dịch, giữ ĐÚNG SỐ LƯỢNG PHẦN TỬ (\(inputTexts.count)) và ĐÚNG THỨ TỰ. Không giải thích, không markdown.

        \(inputJSONString)
        """

        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ],
            "generationConfig": [
                "temperature": 0.3,
                "responseMimeType": "application/json"
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 25
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw TranslationError.invalidResponse
        }

        guard (200...299).contains(http.statusCode) else {
            let errText = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw TranslationError.apiError("Gemini API lỗi (\(http.statusCode)): \(errText.prefix(200))")
        }

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = root["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let rawText = parts.first?["text"] as? String else {
            throw TranslationError.invalidResponse
        }

        let cleaned = stripCodeFence(rawText)
        guard let translatedData = cleaned.data(using: .utf8),
              let translatedArray = try JSONSerialization.jsonObject(with: translatedData) as? [String],
              translatedArray.count == blocks.count else {
            throw TranslationError.invalidResponse
        }

        var updated = blocks
        for i in updated.indices {
            let value = translatedArray[i].trimmingCharacters(in: .whitespacesAndNewlines)
            updated[i].translatedText = value.isEmpty ? updated[i].originalText : value
        }
        return updated
    }

    private static func stripCodeFence(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            if let firstNewline = s.firstIndex(of: "\n") {
                s = String(s[s.index(after: firstNewline)...])
            }
            if let endRange = s.range(of: "```", options: .backwards) {
                s = String(s[..<endRange.lowerBound])
            }
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
