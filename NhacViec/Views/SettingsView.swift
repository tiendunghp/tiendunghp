import SwiftUI
import UserNotifications
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Quyền thông báo & Đảo trực tiếp") {
                    HStack {
                        Label("Thông báo & Chuông báo", systemImage: "bell.badge.fill")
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

                    HStack {
                        Label("Hoạt động trực tiếp (ngoài màn hình khóa)", systemImage: "platter.filled.top.iphone")
                        Spacer()
                        Text(liveActivityManager.isSupported ? "Sẵn sàng" : "Chưa bật")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(liveActivityManager.isSupported ? .green : .orange)
                    }

                    if !liveActivityManager.isSupported {
                        Button("Mở Cài đặt máy để bật Hoạt động trực tiếp") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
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

                    Picker("Thời gian báo lại", selection: Binding(
                        get: { viewModel.preferences.defaultSnoozeMinutes },
                        set: { value in viewModel.updatePreferences { $0.defaultSnoozeMinutes = value } }
                    )) {
                        Text("5 phút").tag(5)
                        Text("10 phút").tag(10)
                        Text("15 phút").tag(15)
                        Text("30 phút").tag(30)
                    }

                    Toggle("Bật báo khẩn cấp", isOn: Binding(
                        get: { viewModel.preferences.defaultTimeSensitive },
                        set: { value in viewModel.updatePreferences { $0.defaultTimeSensitive = value } }
                    ))
                    .tint(.orange)

                    Toggle("Tự động cập nhật Đảo trực tiếp", isOn: Binding(
                        get: { viewModel.preferences.autoStartLiveActivity },
                        set: { value in viewModel.updatePreferences { $0.autoStartLiveActivity = value } }
                    ))
                    .tint(.indigo)
                }

                Section("Cách đưa Ghi chú & Nhắc việc ra màn hình chính") {
                    VStack(alignment: .leading, spacing: 8) {
                        guideStep(number: "1", text: "Nhấn giữ vào vùng trống trên màn hình chính điện thoại đến khi các biểu tượng rung lắc.")
                        guideStep(number: "2", text: "Chạm nút dấu cộng (+) ở góc trên bên trái và tìm \"Nhắc Việc\".")
                        guideStep(number: "3", text: "Chọn tiện ích \"Ghi chú dính màu\" (lật nhiều ghi chú và chạm 1 lần để viết ngay), \"Nhắc việc tương tác\" (đánh dấu xong trực tiếp) hoặc \"Đếm ngược hạn chót\".")
                        guideStep(number: "4", text: "Trên màn hình khóa, bạn cũng có thể thêm tiện ích đếm ngược hạn chót ngay dưới đồng hồ.")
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
