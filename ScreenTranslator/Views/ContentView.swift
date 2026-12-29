import SwiftUI
import PhotosUI

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        TabView {
            TranslatorHomeView()
                .tabItem {
                    Label("Dịch ảnh", systemImage: "text.bubble")
                }

            ShortcutGuideView()
                .tabItem {
                    Label("Phím tắt", systemImage: "command")
                }

            SettingsView()
                .tabItem {
                    Label("Cài đặt", systemImage: "gearshape")
                }
        }
    }
}

struct TranslatorHomeView: View {
    @EnvironmentObject private var settings: AppSettings

    @State private var selectedItem: PhotosPickerItem?
    @State private var originalImage: UIImage?
    @State private var translatedImage: UIImage?
    @State private var blocks: [TextBlock] = []
    @State private var showOriginal = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var savedToast = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            Label("Chọn ảnh truyện", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        Button {
                            pasteFromClipboard()
                        } label: {
                            Label("Dán ảnh", systemImage: "doc.on.clipboard")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }

                    if isProcessing {
                        VStack(spacing: 10) {
                            ProgressView()
                                .controlSize(.large)
                            Text("Đang quét chữ và dịch sang tiếng Việt...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(32)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    }

                    if let originalImage {
                        if translatedImage != nil {
                            Picker("Chế độ xem", selection: $showOriginal) {
                                Text("Đã dịch").tag(false)
                                Text("Ảnh gốc").tag(true)
                            }
                            .pickerStyle(.segmented)
                        }

                        let displayImage = (showOriginal ? originalImage : (translatedImage ?? originalImage))

                        Image(uiImage: displayImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                            )

                        HStack(spacing: 12) {
                            Button {
                                Task { await runTranslation(on: originalImage) }
                            } label: {
                                Label("Dịch lại", systemImage: "arrow.clockwise")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isProcessing)

                            if let translatedImage {
                                Button {
                                    UIImageWriteToSavedPhotosAlbum(translatedImage, nil, nil, nil)
                                    savedToast = true
                                } label: {
                                    Label(savedToast ? "Đã lưu" : "Lưu ảnh", systemImage: savedToast ? "checkmark" : "square.and.arrow.down")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    } else {
                        ContentUnavailableView(
                            "Chưa có ảnh nào",
                            systemImage: "book.pages",
                            description: Text("Chọn một trang truyện tiếng Anh hoặc dán ảnh chụp màn hình để thử dịch. Khi đọc truyện, hãy dùng Phím tắt (tab Phím tắt) để dịch nhanh!")
                        )
                        .padding(.top, 40)
                    }

                    if !blocks.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Các khung thoại đã dịch (\(blocks.count))")
                                .font(.headline)

                            ForEach(blocks) { block in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(block.originalText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(block.translatedText)
                                        .font(.body)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .padding()
                .frame(maxWidth: 900)
            }
            .navigationTitle("Screen Translator")
            .onChange(of: selectedItem) { _, newValue in
                guard let newValue else { return }
                Task {
                    if let data = try? await newValue.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            self.originalImage = image
                            self.translatedImage = nil
                            self.savedToast = false
                            self.showOriginal = false
                        }
                        await runTranslation(on: image)
                    }
                }
            }
        }
    }

    private func pasteFromClipboard() {
        if let image = UIPasteboard.general.image {
            originalImage = image
            translatedImage = nil
            savedToast = false
            showOriginal = false
            Task { await runTranslation(on: image) }
        } else {
            errorMessage = "Bảng nhớ tạm hiện không có ảnh nào."
        }
    }

    private func runTranslation(on image: UIImage) async {
        await MainActor.run {
            isProcessing = true
            errorMessage = nil
            savedToast = false
        }
        do {
            let result = try await TranslationPipeline.process(image: image, settings: settings)
            await MainActor.run {
                self.translatedImage = result.renderedImage
                self.blocks = result.blocks
                self.isProcessing = false
                if result.blocks.isEmpty {
                    self.errorMessage = "Không tìm thấy chữ tiếng Anh nào trong ảnh."
                }
            }
        } catch {
            await MainActor.run {
                self.isProcessing = false
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
