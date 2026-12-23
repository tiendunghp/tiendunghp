import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var notificationManager = NotificationManager.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Quyền thông báo & Chuông") {
                    HStack {
                        Label("Trạng thái thông báo", systemImage: "bell.badge.fill")
                        Spacer()
                        Text(statusText)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(statusColor)
                    }

                    if notificationManager.authorizationStatus != .authorized {
                        Button("Cấp quyền thông báo & chuông báo") {
                            Task {
                                _ = await notificationManager.requestAuthorization()
                            }
                        }
                    }
                }

                Section("Mặc định khi tạo nhắc việc") {
                    NavigationLink {
                        AlarmSoundPickerView(selectedSound: Binding(
                            get: { viewModel.preferences.defaultSound },
                            set: { newSound in
                                viewModel.updatePreferences { $0.defaultSound = newSound }
                            }
                        ))
                    } label: {
                        HStack {
                            Label("Chuông mặc định", systemImage: "music.note")
                            Spacer()
                            Text(viewModel.preferences.defaultSound.title)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Picker("Thời gian báo lại (Snooze)", selection: Binding(
                        get: { viewModel.preferences.defaultSnoozeMinutes },
                        set: { value in viewModel.updatePreferences { $0.defaultSnoozeMinutes = value } }
                    )) {
                        Text("5 phút").tag(5)
                        Text("10 phút").tag(10)
                        Text("15 phút").tag(15)
                        Text("30 phút").tag(30)
                    }

                    Toggle("Bật báo khẩn cấp (Time-Sensitive)", isOn: Binding(
                        get: { viewModel.preferences.defaultTimeSensitive },
                        set: { value in viewModel.updatePreferences { $0.defaultTimeSensitive = value } }
                    ))
                    .tint(.orange)

                    Toggle("Tự động cập nhật Dynamic Island", isOn: Binding(
                        get: { viewModel.preferences.autoStartLiveActivity },
                        set: { value in viewModel.updatePreferences { $0.autoStartLiveActivity = value } }
                    ))
                    .tint(.indigo)
                }

                Section("Cách đưa Ghi chú & Nhắc việc ra màn hình chính iPhone") {
                    VStack(alignment: .leading, spacing: 8) {
                        guideStep(number: "1", text: "Nhấn giữ vào vùng trống trên màn hình chính iPhone đến khi các biểu tượng rung lắc.")
                        guideStep(number: "2", text: "Chạm nút + (góc trên bên trái) và tìm ứng dụng \"Nhắc Việc\".")
                        guideStep(number: "3", text: "Chọn Widget \"Ghi chú dính màu\" (lật nhiều ghi chú & chạm 1 lần để viết ngay), \"Nhắc việc tương tác\" (tick xong trực tiếp) hoặc \"Đếm ngược hạn chót\".")
                        guideStep(number: "4", text: "Trên màn hình khóa (Lock Screen), bạn cũng có thể thêm Widget đếm ngược hạn chót ngay dưới đồng hồ.")
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Cài đặt")
        }
    }

    private func guideStep(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.indigo, in: Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var statusText: String {
        switch notificationManager.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return "Đã bật"
        case .denied: return "Đang tắt"
        case .notDetermined: return "Chưa cấp quyền"
        @unknown default: return "Không rõ"
        }
    }

    private var statusColor: Color {
        switch notificationManager.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return .green
        case .denied: return .red
        default: return .orange
        }
    }
}
