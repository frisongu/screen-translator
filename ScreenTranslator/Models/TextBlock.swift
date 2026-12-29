import Foundation
import CoreGraphics

struct TextBlock: Identifiable {
    let id = UUID()
    let originalText: String
    var translatedText: String
    /// Normalized rect in UIKit coordinates (origin at top-left, range 0...1)
    let normalizedRect: CGRect
}
