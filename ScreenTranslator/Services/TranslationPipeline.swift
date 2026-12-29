import Foundation
import UIKit

struct TranslationPipelineResult {
    let renderedImage: UIImage
    let blocks: [TextBlock]
}

enum TranslationPipeline {
    static func process(image: UIImage, settings: AppSettings = .shared) async throws -> TranslationPipelineResult {
        let ocrBlocks = try await OCRService.recognizeEnglishBlocks(
            in: image,
            groupBubbles: settings.groupBubbles
        )
        guard !ocrBlocks.isEmpty else {
            return TranslationPipelineResult(renderedImage: image, blocks: [])
        }

        let translatedBlocks = try await TranslationService.translateBlocks(ocrBlocks, settings: settings)
        let rendered = ImageOverlayRenderer.render(
            originalImage: image,
            blocks: translatedBlocks,
            settings: settings
        )
        return TranslationPipelineResult(renderedImage: rendered, blocks: translatedBlocks)
    }
}
