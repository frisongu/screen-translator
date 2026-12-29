import Foundation
import UIKit
import Vision

enum OCRService {
    static func recognizeEnglishBlocks(in image: UIImage, groupBubbles: Bool) async throws -> [TextBlock] {
        guard let cgImage = normalizedCGImage(from: image) else {
            return []
        }

        let lines: [(text: String, rect: CGRect)] = try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { req, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                let observations = (req.results as? [VNRecognizedTextObservation]) ?? []
                var results: [(String, CGRect)] = []

                for obs in observations {
                    guard let candidate = obs.topCandidates(1).first else { continue }
                    let cleaned = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleaned.isEmpty else { continue }

                    let bb = obs.boundingBox
                    let uiRect = CGRect(
                        x: bb.origin.x,
                        y: 1.0 - bb.origin.y - bb.size.height,
                        width: bb.size.width,
                        height: bb.size.height
                    )
                    results.append((cleaned, uiRect))
                }

                continuation.resume(returning: results)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US", "en-GB"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }

        guard !lines.isEmpty else { return [] }

        let grouped = groupBubbles ? mergeLinesIntoBubbles(lines) : lines

        let sorted = grouped.sorted { a, b in
            let sameRow = abs(a.rect.minY - b.rect.minY) < max(a.rect.height, b.rect.height) * 0.45
            if sameRow {
                return a.rect.minX < b.rect.minX
            }
            return a.rect.minY < b.rect.minY
        }

        return sorted.map {
            TextBlock(originalText: $0.text, translatedText: $0.text, normalizedRect: $0.rect)
        }
    }

    private static func mergeLinesIntoBubbles(_ lines: [(text: String, rect: CGRect)]) -> [(text: String, rect: CGRect)] {
        var remaining = lines.sorted { $0.rect.minY < $1.rect.minY }
        var clusters: [[(text: String, rect: CGRect)]] = []

        while !remaining.isEmpty {
            var currentCluster = [remaining.removeFirst()]
            var didMerge = true

            while didMerge {
                didMerge = false
                var nextRemaining: [(text: String, rect: CGRect)] = []

                for candidate in remaining {
                    if currentCluster.contains(where: { shouldMerge($0.rect, candidate.rect) }) {
                        currentCluster.append(candidate)
                        didMerge = true
                    } else {
                        nextRemaining.append(candidate)
                    }
                }
                remaining = nextRemaining
            }

            clusters.append(currentCluster)
        }

        return clusters.map { cluster in
            let ordered = cluster.sorted { a, b in
                if abs(a.rect.minY - b.rect.minY) < min(a.rect.height, b.rect.height) * 0.5 {
                    return a.rect.minX < b.rect.minX
                }
                return a.rect.minY < b.rect.minY
            }
            let combinedText = joinComicLines(ordered.map { $0.text })
            let unionRect = ordered.dropFirst().reduce(ordered[0].rect) { $0.union($1.rect) }
            return (combinedText, unionRect)
        }
    }

    private static func shouldMerge(_ a: CGRect, _ b: CGRect) -> Bool {
        let avgHeight = max((a.height + b.height) / 2.0, 0.005)
        let verticalGap = max(b.minY - a.maxY, a.minY - b.maxY, 0)
        let maxAllowedGap = avgHeight * 1.15

        guard verticalGap <= maxAllowedGap else { return false }

        let overlapX = min(a.maxX, b.maxX) - max(a.minX, b.minX)
        let minWidth = min(a.width, b.width)
        let centerDistanceX = abs(a.midX - b.midX)

        return overlapX > -minWidth * 0.15 || centerDistanceX < max(a.width, b.width) * 0.55
    }

    private static func joinComicLines(_ lines: [String]) -> String {
        var result = ""
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if result.isEmpty {
                result = trimmed
            } else if result.hasSuffix("-") && trimmed.first?.isLetter == true {
                result.removeLast()
                result += trimmed
            } else {
                result += " " + trimmed
            }
        }
        return result
    }

    private static func normalizedCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up, let cg = image.cgImage {
            return cg
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return rendered.cgImage
    }
}
