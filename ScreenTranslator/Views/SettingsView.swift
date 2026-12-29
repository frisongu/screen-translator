import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Bộ máy dịch (Anh → Việt)") {
                    Picker("Công cụ dịch", selection: $settings.engine) {
                        ForEach(TranslationEngine.allCases) { engine in
                            Text(engine.displayName).tag(engine)
                        }
                    }

                    if settings.engine == .gemini {
                        SecureField("Gemini API Key (miễn phí tại aistudio.google.com)", text: $settings.geminiApiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        TextField("Tên model (mặc định: gemini-2.5-flash)", text: $settings.geminiModel)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        Text("Nếu chưa nhập key hoặc hết lượt, app sẽ tự chuyển tạm sang Google Dịch miễn phí để không bị gián đoạn.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Tối ưu cho đọc truyện tranh") {
                    Toggle("Gộp dòng thành khung thoại (Bubble)", isOn: $settings.groupBubbles)
                    Toggle("Văn phong truyện tranh (khi dùng Gemini)", isOn: $settings.comicMode)
                }

                Section("Giao diện chữ dịch đè lên ảnh") {
                    Picker("Màu khung", selection: $settings.overlayTheme) {
                        ForEach(OverlayTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }

                    VStack(alignment: .leading) {
                        Text("Độ mờ nền khung: \(Int(settings.overlayOpacity * 100))%")
                        Slider(value: $settings.overlayOpacity, in: 0.6...1.0, step: 0.02)
                    }

                    VStack(alignment: .leading) {
                        Text("Cỡ chữ: \(String(format: "%.1f", settings.fontScale))x")
                        Slider(value: $settings.fontScale, in: 0.7...1.5, step: 0.05)
                    }
                }

                Section("Thông tin") {
                    LabeledContent("Tên app", value: "Screen Translator")
                    LabeledContent("Phiên bản", value: "1.0.0")
                    LabeledContent("Nền tảng", value: "iPadOS / iOS 18+")
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
