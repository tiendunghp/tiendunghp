import SwiftUI
import PhotosUI

struct ThemeStudioView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var selectedPhotoItem: PhotosPickerItem? = nil

    private var themeBinding: Binding<ThemeConfiguration> {
        Binding(
            get: { viewModel.preferences.theme },
            set: { newTheme in
                viewModel.updatePreferences { $0.theme = newTheme }
            }
        )
    }

    private let gridColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Live Mini Preview Card
                ZStack {
                    ThemedBackgroundView(
                        config: viewModel.preferences.theme,
                        customImage: viewModel.customBackgroundImage
                    )
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nhắc Việc cho Lê Tiến Dũng")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(viewModel.preferences.theme.usesLightHeaderText ? .white : .primary)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Xem trước thẻ nội dung")
                                    .font(.caption.weight(.bold))
                                Text("Màu nhấn, độ mờ và bo góc áp dụng tức thì")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "bell.badge.fill")
                                .foregroundStyle(viewModel.preferences.theme.preset.accentColor)
                        }
                        .padding(12)
                        .themedCard(viewModel.preferences.theme)
                    }
                    .padding(14)
                }
                .frame(height: 146)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)

                // Custom Device Photo Background
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ảnh nền từ thư viện máy")
                        .font(.headline)

                    HStack(spacing: 10) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Label(
                                viewModel.customBackgroundImage == nil ? "Chọn ảnh từ máy" : "Đổi ảnh nền khác",
                                systemImage: "photo.on.rectangle.angled"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(viewModel.preferences.theme.preset.accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.white)
                        }

                        if viewModel.customBackgroundImage != nil {
                            Button(role: .destructive) {
                                viewModel.clearCustomBackgroundPhoto()
                            } label: {
                                Label("Xóa ảnh", systemImage: "trash")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                    .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if viewModel.customBackgroundImage != nil {
                        Toggle("Dùng ảnh của máy làm hình nền", isOn: themeBinding.useCustomPhotoBackground)
                            .tint(viewModel.preferences.theme.preset.accentColor)
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                // 9 Seasonal & Nature Themes Grid
                VStack(alignment: .leading, spacing: 10) {
                    Text("Bộ sưu tập chủ đề (9 phong cách)")
                        .font(.headline)

                    LazyVGrid(columns: gridColumns, spacing: 10) {
                        ForEach(AppThemePreset.allCases) { preset in
                            let isSelected = !viewModel.preferences.theme.useCustomPhotoBackground && viewModel.preferences.theme.preset == preset
                            Button {
                                FeedbackService.shared.gentleTap()
                                viewModel.updatePreferences {
                                    $0.theme.preset = preset
                                    $0.theme.useCustomPhotoBackground = false
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(preset.iconEmoji)
                                            .font(.title2)
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(.white)
                                                .background(Circle().fill(preset.accentColor))
                                        }
                                    }
                                    Text(preset.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(preset.prefersLightForegroundOnBackground ? .white : .primary)
                                        .lineLimit(1)
                                    Text(preset.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(preset.prefersLightForegroundOnBackground ? .white.opacity(0.82) : .secondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, minHeight: 102, alignment: .topLeading)
                                .background(
                                    LinearGradient(
                                        colors: preset.gradientColors,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(isSelected ? preset.accentColor : Color.black.opacity(0.08), lineWidth: isSelected ? 3 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Detailed Theme Configuration Sliders
                VStack(alignment: .leading, spacing: 14) {
                    Text("Tùy chỉnh cấu hình chủ đề")
                        .font(.headline)

                    sliderRow(
                        title: "Độ mờ hình nền",
                        valueText: "\(Int(viewModel.preferences.theme.backgroundBlur))",
                        value: themeBinding.backgroundBlur,
                        range: 0...20
                    )

                    sliderRow(
                        title: "Lớp phủ làm dịu nền (dễ đọc chữ)",
                        valueText: "\(Int(viewModel.preferences.theme.overlayDarkness * 100))%",
                        value: themeBinding.overlayDarkness,
                        range: 0...0.75
                    )

                    sliderRow(
                        title: "Độ đậm thẻ nội dung",
                        valueText: "\(Int(viewModel.preferences.theme.cardOpacity * 100))%",
                        value: themeBinding.cardOpacity,
                        range: 0.72...1.0
                    )

                    sliderRow(
                        title: "Độ bo góc thẻ",
                        valueText: "\(Int(viewModel.preferences.theme.cardCornerRadius))",
                        value: themeBinding.cardCornerRadius,
                        range: 12...26
                    )

                    Divider()

                    Toggle("Hiệu ứng trang trí nhẹ theo chủ đề", isOn: themeBinding.enableAmbientEffects)
                        .tint(viewModel.preferences.theme.preset.accentColor)

                    Toggle("Bố cục gọn gàng (hiển thị nhiều việc hơn)", isOn: themeBinding.compactDensity)
                        .tint(viewModel.preferences.theme.preset.accentColor)

                    Button("Khôi phục cấu hình chủ đề mặc định") {
                        viewModel.updatePreferences { $0.theme = ThemeConfiguration() }
                        viewModel.showToast("Đã khôi phục giao diện mặc định")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Chủ đề & Hình nền")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    viewModel.setCustomBackgroundPhoto(data: data)
                }
            }
        }
    }

    private func sliderRow(title: String, valueText: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(valueText)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .tint(viewModel.preferences.theme.preset.accentColor)
        }
    }
}
