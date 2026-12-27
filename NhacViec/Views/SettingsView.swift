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
                Section("Giao diện & Chủ đề") {
                    NavigationLink {
                        ThemeStudioView()
                            .environmentObject(viewModel)
                    } label: {
                        HStack {
                            Label("Chủ đề, Kính lỏng & Ảnh nền", systemImage: "paintpalette.fill")
                            Spacer()
                            Text(viewModel.preferences.theme.useCustomPhotoBackground ? "Ảnh của máy" : "\(viewModel.preferences.theme.preset.iconEmoji) \(viewModel.preferences.theme.preset.title)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Picker("Chế độ Sáng / Tối", selection: Binding(
                        get: { viewModel.preferences.theme.appearanceMode },
                        set: { mode in viewModel.updatePreferences { $0.theme.appearanceMode = mode } }
                    )) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Label(mode.title, systemImage: mode.iconName).tag(mode)
                        }
                    }

                    Toggle("Hiệu ứng Kính lỏng (Glass iOS 27)", isOn: Binding(
                        get: { viewModel.preferences.theme.enableLiquidGlass },
                        set: { v in viewModel.updatePreferences { $0.theme.enableLiquidGlass = v } }
                    ))
                    .tint(viewModel.preferences.theme.preset.accentColor)
                }

                Section("Phản hồi rung, âm thanh & Chống trì hoãn") {
                    Toggle("Rung sắc nét khi đánh dấu hoàn thành", isOn: Binding(
                        get: { viewModel.preferences.enableHaptics },
                        set: { v in viewModel.updatePreferences { $0.enableHaptics = v } }
                    ))
                    .tint(viewModel.preferences.theme.preset.accentColor)

                    Toggle("Âm thanh nhẹ khi hoàn thành việc", isOn: Binding(
                        get: { viewModel.preferences.enableCompletionSound },
                        set: { v in viewModel.updatePreferences { $0.enableCompletionSound = v } }
                    ))
                    .tint(viewModel.preferences.theme.preset.accentColor)

                    Toggle("Nhắc nhẹ Hộp Ủ ý tưởng mỗi sáng Chủ Nhật", isOn: Binding(
                        get: { viewModel.preferences.sundaySomedayReviewEnabled },
                        set: { v in
                            viewModel.updatePreferences { $0.sundaySomedayReviewEnabled = v }
                            NotificationManager.shared.scheduleSundaySomedayReview(enabled: v)
                        }
                    ))
                    .tint(viewModel.preferences.theme.preset.accentColor)
                }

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
                            Task { _ = await notificationManager.requestAuthorization() }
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
                    .tint(viewModel.preferences.theme.preset.accentColor)
                }

                Section("Nút Tác vụ & Tiện ích màn hình chính") {
                    VStack(alignment: .leading, spacing: 8) {
                        guideStep(number: "1", text: "Nhấn giữ màn hình chính → chạm (+) → tìm \"Nhắc Việc\" để thêm tiện ích: Nhắc việc (Nhỏ/Vừa/Lớn), Ghi chú dính màu, Thanh tiến độ Kế hoạch, Chuỗi chặng Kế hoạch, Đoán việc tiếp theo hoặc Chế độ chờ ngang (StandBy).")
                        guideStep(number: "2", text: "Gán Nút Tác vụ (Action Button): vào Cài đặt iPhone → Nút Tác vụ → Phím tắt → chọn \"Ghi chú giọng nói trên Nhắc Việc\".")
                        guideStep(number: "3", text: "Gắn Chế độ Tập trung: vào Cài đặt iPhone → Tập trung → Chọn Làm việc hoặc Cá nhân → Bộ lọc Tập trung → chọn \"Nhắc Việc\".")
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
                .background(viewModel.preferences.theme.preset.accentColor, in: Circle())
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
