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

                Section("Chuông báo, Nút Tác vụ & Tiện ích") {
                    VStack(alignment: .leading, spacing: 10) {
                        guideStep(
                            number: "1",
                            title: "Ghim Widget lên Màn hình chính (Home Screen)",
                            text: "Nhấn giữ vùng trống trên Màn hình chính → chạm (+) hoặc Sửa → Thêm tiện ích → tìm \"Nhắc Việc\" → chọn \"Lịch & Nhắc việc\" (Nhỏ/Vừa/Lớn có chấm đỏ lịch tuần), \"Ghi chú dính màu\", \"Thanh tiến độ Kế hoạch\" hoặc \"Chuỗi chặng\" → bấm Thêm tiện ích."
                        )
                        Divider()
                        guideStep(
                            number: "2",
                            title: "Ghim Widget lên Màn hình khóa (Lock Screen)",
                            text: "Mở khóa Face ID tại Màn hình khóa → nhấn giữ màn hình → bấm Tùy chỉnh → chọn Màn hình khóa → chạm khung tiện ích ngay dưới đồng hồ (hoặc dòng ngày trên đồng hồ) → tìm \"Nhắc Việc\" → chọn \"Lịch & Nhắc việc\" hoặc \"Đếm ngược hạn chót\" → bấm Xong."
                        )
                        Divider()
                        guideStep(
                            number: "3",
                            title: "Gán Nút Tác vụ (Action Button)",
                            text: "Vào Cài đặt iPhone → Nút Tác vụ → Phím tắt → chọn \"Ghi chú giọng nói trên Nhắc Việc\" để đọc nhanh công việc mọi lúc."
                        )
                        Divider()
                        guideStep(
                            number: "4",
                            title: "Gắn Chế độ Tập trung (Focus Mode)",
                            text: "Vào Cài đặt iPhone → Tập trung → chọn Làm việc hoặc Cá nhân → Bộ lọc Tập trung → chọn \"Nhắc Việc\" để Widget tự lọc đúng nhóm việc."
                        )
                    }
                    .padding(.vertical, 4)

                    Button {
                        AppGroupStore.shared.reloadWidgets()
                        viewModel.bannerMessage = "Đã đồng bộ lại toàn bộ Widget Màn hình chính & Màn hình khóa!"
                        FeedbackService.shared.gentleTap()
                    } label: {
                        Label("Đồng bộ ngay tất cả Widget", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(viewModel.preferences.theme.preset.accentColor)
                    }
                }
            }
            .navigationTitle("Cài đặt")
        }
    }

    private func guideStep(number: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(viewModel.preferences.theme.preset.accentColor, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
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
