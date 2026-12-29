import Foundation
import AppIntents
import UIKit
import UniformTypeIdentifiers

struct TranslateScreenIntent: AppIntent {
    static var title: LocalizedStringResource = "Dịch màn hình (Anh → Việt)"
    static var description = IntentDescription("Nhận ảnh chụp màn hình hoặc trang truyện tiếng Anh, dịch sang tiếng Việt và vẽ đè chữ dịch lên đúng vị trí gốc.")
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Ảnh chụp màn hình",
        description: "Ảnh đầu vào từ hành động Chụp ảnh màn hình (Take Screenshot).",
        supportedContentTypes: [.image]
    )
    var image: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Dịch ảnh \(\.$image) sang tiếng Việt")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let data = image.data
        guard let inputImage = UIImage(data: data) else {
            throw NSError(
                domain: "ScreenTranslator",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Không thể đọc được ảnh đầu vào."]
            )
        }

        let result = try await TranslationPipeline.process(image: inputImage, settings: .shared)

        guard let pngData = result.renderedImage.pngData() else {
            throw NSError(
                domain: "ScreenTranslator",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Không thể xuất ảnh đã dịch."]
            )
        }

        let outputFile = IntentFile(
            data: pngData,
            filename: "translated.png",
            type: .png
        )

        return .result(value: outputFile)
    }
}

struct ScreenTranslatorShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TranslateScreenIntent(),
            phrases: [
                "Dịch màn hình bằng \(.applicationName)",
                "Dịch truyện bằng \(.applicationName)"
            ],
            shortTitle: "Dịch màn hình",
            systemImageName: "text.bubble.fill"
        )
    }
}
