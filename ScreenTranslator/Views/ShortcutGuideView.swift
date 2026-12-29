import SwiftUI

struct ShortcutGuideView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Cách thiết lập Phím tắt (Shortcuts) trên iPad") {
                    StepRow(
                        number: "1",
                        title: "Mở app Phím tắt (Shortcuts)",
                        detail: "Bấm dấu + ở góc trên bên phải để tạo phím tắt mới, đặt tên là \"Dịch truyện\"."
                    )
                    StepRow(
                        number: "2",
                        title: "Thêm: Chụp ảnh màn hình",
                        detail: "Tìm và thêm hành động \"Chụp ảnh màn hình\" (Take Screenshot)."
                    )
                    StepRow(
                        number: "3",
                        title: "Thêm: Dịch màn hình (Screen Translator)",
                        detail: "Tìm hành động của app Screen Translator: \"Dịch màn hình (Anh → Việt)\". Nó sẽ tự lấy đầu vào là Ảnh chụp màn hình."
                    )
                    StepRow(
                        number: "4",
                        title: "Thêm: Xem nhanh (Quick Look)",
                        detail: "Thêm hành động \"Xem nhanh\" (Quick Look) ngay bên dưới để ảnh đã dịch hiện đè lên màn hình đọc truyện. Đọc xong bấm X là đọc tiếp."
                    )
                }

                Section("Mẹo gọi nhanh không cần thoát app truyện trên iPad") {
                    Label("Bật nút Home ảo (AssistiveTouch): Cài đặt → Trợ năng → Cảm ứng → AssistiveTouch → gán \"Dịch truyện\" vào Chạm hai lần hoặc Nhấn giữ. Trải nghiệm gần giống nút nổi EZ Screen Translator nhất!", systemImage: "hand.tap")
                    Label("Thêm vào Trung tâm điều khiển (Control Center): vuốt góc trên phải xuống bấm 1 chạm là dịch.", systemImage: "slider.horizontal.3")
                    Label("Gắn phím tắt trên bàn phím ngoài (nếu có dùng bàn phím với iPad).", systemImage: "keyboard")
                }
            }
            .navigationTitle("Hướng dẫn Phím tắt")
        }
    }
}

private struct StepRow: View {
    let number: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.accentColor, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
