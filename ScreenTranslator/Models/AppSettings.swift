import Foundation
import SwiftUI

enum TranslationEngine: String, CaseIterable, Identifiable {
    case googleFree = "google_free"
    case gemini = "gemini"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .googleFree:
            return "Google Dịch (Miễn phí, không cần Key)"
        case .gemini:
            return "Gemini API (Dịch truyện tự nhiên)"
        }
    }
}

enum OverlayTheme: String, CaseIterable, Identifiable {
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light:
            return "Nền sáng / Chữ đen (Hợp truyện trắng đen)"
        case .dark:
            return "Nền tối / Chữ trắng (Dễ nhìn ban đêm)"
        }
    }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let engine = "st_translation_engine"
        static let geminiApiKey = "st_gemini_api_key"
        static let geminiModel = "st_gemini_model"
        static let overlayTheme = "st_overlay_theme"
        static let overlayOpacity = "st_overlay_opacity"
        static let groupBubbles = "st_group_bubbles"
        static let fontScale = "st_font_scale"
        static let comicMode = "st_comic_mode"
    }

    @Published var engine: TranslationEngine {
        didSet { defaults.set(engine.rawValue, forKey: Keys.engine) }
    }

    @Published var geminiApiKey: String {
        didSet { defaults.set(geminiApiKey, forKey: Keys.geminiApiKey) }
    }

    @Published var geminiModel: String {
        didSet { defaults.set(geminiModel, forKey: Keys.geminiModel) }
    }

    @Published var overlayTheme: OverlayTheme {
        didSet { defaults.set(overlayTheme.rawValue, forKey: Keys.overlayTheme) }
    }

    @Published var overlayOpacity: Double {
        didSet { defaults.set(overlayOpacity, forKey: Keys.overlayOpacity) }
    }

    @Published var groupBubbles: Bool {
        didSet { defaults.set(groupBubbles, forKey: Keys.groupBubbles) }
    }

    @Published var fontScale: Double {
        didSet { defaults.set(fontScale, forKey: Keys.fontScale) }
    }

    @Published var comicMode: Bool {
        didSet { defaults.set(comicMode, forKey: Keys.comicMode) }
    }

    init() {
        let engineRaw = defaults.string(forKey: Keys.engine) ?? TranslationEngine.googleFree.rawValue
        self.engine = TranslationEngine(rawValue: engineRaw) ?? .googleFree

        self.geminiApiKey = defaults.string(forKey: Keys.geminiApiKey) ?? ""
        self.geminiModel = defaults.string(forKey: Keys.geminiModel) ?? "gemini-2.5-flash"

        let themeRaw = defaults.string(forKey: Keys.overlayTheme) ?? OverlayTheme.light.rawValue
        self.overlayTheme = OverlayTheme(rawValue: themeRaw) ?? .light

        let savedOpacity = defaults.object(forKey: Keys.overlayOpacity) as? Double
        self.overlayOpacity = savedOpacity ?? 0.94

        let savedGroup = defaults.object(forKey: Keys.groupBubbles) as? Bool
        self.groupBubbles = savedGroup ?? true

        let savedScale = defaults.object(forKey: Keys.fontScale) as? Double
        self.fontScale = savedScale ?? 1.0

        let savedComic = defaults.object(forKey: Keys.comicMode) as? Bool
        self.comicMode = savedComic ?? true
    }
}
