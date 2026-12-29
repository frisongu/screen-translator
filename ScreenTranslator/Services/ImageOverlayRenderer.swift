import Foundation
import UIKit

enum ImageOverlayRenderer {
    static func render(
        originalImage: UIImage,
        blocks: [TextBlock],
        settings: AppSettings = .shared
    ) -> UIImage {
        let size = originalImage.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = originalImage.scale
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { context in
            let cgCtx = context.cgContext
            originalImage.draw(in: CGRect(origin: .zero, size: size))

            let isDark = settings.overlayTheme == .dark
            let bgColor = isDark
                ? UIColor(white: 0.08, alpha: settings.overlayOpacity)
                : UIColor(white: 1.0, alpha: settings.overlayOpacity)
            let borderColor = isDark
                ? UIColor(white: 1.0, alpha: 0.18)
                : UIColor(white: 0.0, alpha: 0.12)
            let textColor: UIColor = isDark ? .white : .black

            for block in blocks {
                let rawRect = CGRect(
                    x: block.normalizedRect.origin.x * size.width,
                    y: block.normalizedRect.origin.y * size.height,
                    width: block.normalizedRect.size.width * size.width,
                    height: block.normalizedRect.size.height * size.height
                )

                let padX = max(rawRect.width * 0.06, 6.0)
                let padY = max(rawRect.height * 0.06, 4.0)

                var boxRect = rawRect.insetBy(dx: -padX, dy: -padY)
                boxRect.origin.x = max(2, boxRect.origin.x)
                boxRect.origin.y = max(2, boxRect.origin.y)
                if boxRect.maxX > size.width - 2 {
                    boxRect.size.width = size.width - 2 - boxRect.origin.x
                }
                if boxRect.maxY > size.height - 2 {
                    boxRect.size.height = size.height - 2 - boxRect.origin.y
                }

                let minTextHeight = max(boxRect.height, 24)
                let availableRect = CGRect(
                    x: boxRect.origin.x,
                    y: boxRect.origin.y,
                    width: max(boxRect.width, 32),
                    height: minTextHeight
                )

                let cornerRadius = min(max(availableRect.height * 0.18, 6), 18)
                let path = UIBezierPath(roundedRect: availableRect, cornerRadius: cornerRadius)

                cgCtx.saveGState()
                bgColor.setFill()
                path.fill()
                borderColor.setStroke()
                path.lineWidth = max(size.width / 1200.0, 0.8)
                path.stroke()
                cgCtx.restoreGState()

                let innerRect = availableRect.insetBy(dx: max(padX * 0.6, 4), dy: max(padY * 0.5, 3))
                let text = block.translatedText

                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.alignment = .center
                paragraphStyle.lineBreakMode = .byWordWrapping
                paragraphStyle.lineSpacing = 1.0

                let font = bestFitFont(
                    for: text,
                    in: innerRect.size,
                    scaleMultiplier: settings.fontScale,
                    paragraphStyle: paragraphStyle
                )

                let attributes: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: textColor,
                    .paragraphStyle: paragraphStyle
                ]

                let bounding = (text as NSString).boundingRect(
                    with: CGSize(width: innerRect.width, height: CGFloat.greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attributes,
                    context: nil
                )

                let drawY = innerRect.origin.y + max((innerRect.height - bounding.height) / 2.0, 0)
                let drawRect = CGRect(
                    x: innerRect.origin.x,
                    y: drawY,
                    width: innerRect.width,
                    height: min(bounding.height + 2, innerRect.height)
                )

                (text as NSString).draw(
                    with: drawRect,
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attributes,
                    context: nil
                )
            }
        }
    }

    private static func bestFitFont(
        for text: String,
        in size: CGSize,
        scaleMultiplier: Double,
        paragraphStyle: NSParagraphStyle
    ) -> UIFont {
        let baseMax = min(max(size.height * 0.55, 16.0), 46.0) * scaleMultiplier
        let minFont: CGFloat = 9.0
        var fontSize = max(CGFloat(baseMax), minFont)

        while fontSize > minFont {
            let candidate = UIFont.systemFont(ofSize: fontSize, weight: .semibold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: candidate,
                .paragraphStyle: paragraphStyle
            ]
            let measured = (text as NSString).boundingRect(
                with: CGSize(width: size.width, height: CGFloat.greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs,
                context: nil
            )
            if measured.height <= size.height && measured.width <= size.width + 2 {
                return candidate
            }
            fontSize -= 1.0
        }
        return UIFont.systemFont(ofSize: minFont, weight: .semibold)
    }
}
