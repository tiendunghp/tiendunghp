import SwiftUI
import PhotosUI

struct ThemeStudioView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedPhotoItem: PhotosPickerItem? = nil

    private var theme: ThemeConfiguration { viewModel.preferences.theme }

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
                // Live Mini Preview Card (shows Light/Dark + Liquid Glass iOS 27 live!)
                ZStack {
                    ThemedBackgroundView(
                        config: theme,
                        customImage: viewModel.customBackgroundImage
                    )
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Nhắc Việc cho Lê Tiến Dũng")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(theme.usesLightHeaderText(for: colorScheme) ? .white : .primary)
                            Spacer()
                            Text(theme.enableLiquidGlass ? theme.glassStyle.title : "Thẻ tiêu chuẩn")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .liquidGlassPill(theme)
                        }

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Xem trước hiệu ứng Kính lỏng iOS 27")
                                    .font(.caption.weight(.bold))
                                Text("Độ trong suốt, ánh viền kính & chế độ Sáng/Tối áp dụng ngay")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.title3)
                                .foregroundStyle(theme.preset.accentColor)
                        }
                        .padding(12)
                        .themedCard(theme)
                    }
                    .padding(14)
                }
                .frame(height: 158)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.14), radius: 10, y: 4)

                // Light / Dark / System Appearance Selector
                VStack(alignment: .leading, spacing: 10) {
                    Label("Chế độ Sáng / Tối", systemImage: "circle.lefthalf.filled")
                        .font(.headline)

                    Picker("Chế độ màu", selection: themeBinding.appearanceMode) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Label(mode.title, systemImage: mode.iconName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Chọn Sáng rực rỡ ban ngày, Tối sâu bảo vệ mắt ban đêm hoặc tự động theo iPhone.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                // iOS 27 Liquid Glass Tuning Section
                VStack(alignment: .leading, spacing: 13) {
                    HStack {
                        Label("Hiệu ứng Kính lỏng (Glass iOS 27)", systemImage: "square.on.square.intersection.dashed")
                            .font(.headline)
                        Spacer()
                    }

                    Toggle("Bật hiệu ứng Kính lỏng iOS 27", isOn: themeBinding.enableLiquidGlass)
                        .tint(theme.preset.accentColor)

                    if theme.enableLiquidGlass {
                        // Glass Material Style Selector
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Chất liệu kính")
                                .font(.subheadline.weight(.medium))
                            LazyVGrid(columns: gridColumns, spacing: 8) {
                                ForEach(GlassMaterialStyle.allCases) { style in
                                    let active = theme.glassStyle == style
                                    Button {
                                        FeedbackService.shared.gentleTap()
                                        viewModel.updatePreferences { $0.theme.glassStyle = style }
                                    } label: {
                                        HStack {
                                            Text(style.title)
                                                .font(.caption.weight(.bold))
                                                .lineLimit(1)
                                            Spacer()
                                            if active {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.caption)
                                            }
                                        }
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 9)
                                        .background(
                                            active ? theme.preset.accentColor : Color(.tertiarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                        .foregroundStyle(active ? .white : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        sliderRow(
                            title: "Độ phủ kính (Tint)",
                            valueText: "\(Int(theme.glassTintStrength * 100))%",
                            value: themeBinding.glassTintStrength,
                            range: 0.0...0.65
                        )

                        sliderRow(
                            title: "Ánh viền phản chiếu (Specular Rim)",
                            valueText: "\(Int(theme.glassHighlightIntensity * 100))%",
                            value: themeBinding.glassHighlightIntensity,
                            range: 0.0...1.0
                        )

                        sliderRow(
                            title: "Độ nổi bóng đổ chiều sâu",
                            valueText: "\(Int(theme.glassShadowDepth * 100))%",
                            value: themeBinding.glassShadowDepth,
                            range: 0.0...1.0
                        )
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                // Custom Device Photo Background
                let customPhotoButtonTitle = viewModel.customBackgroundImage == nil ? "Chọn ảnh từ máy" : "Đổi ảnh nền khác"
                let accentColor = theme.preset.accentColor
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ảnh nền từ thư viện máy")
                        .font(.headline)

                    HStack(spacing: 10) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Label(
                                customPhotoButtonTitle,
                                systemImage: "photo.on.rectangle.angled"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                            .tint(theme.preset.accentColor)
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
                            let isSelected = !theme.useCustomPhotoBackground && theme.preset == preset
                            let tileLightText = colorScheme == .dark || preset.prefersLightForegroundOnBackground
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
                                        .foregroundStyle(tileLightText ? .white : .primary)
                                        .lineLimit(1)
                                    Text(preset.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(tileLightText ? .white.opacity(0.82) : .secondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, minHeight: 102, alignment: .topLeading)
                                .background(
                                    LinearGradient(
                                        colors: preset.gradientColors(for: colorScheme),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(isSelected ? preset.accentColor : Color.white.opacity(0.18), lineWidth: isSelected ? 3 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Detailed Theme Configuration Sliders
                VStack(alignment: .leading, spacing: 14) {
                    Text("Tùy chỉnh cấu hình hình nền & bố cục")
                        .font(.headline)

                    sliderRow(
                        title: "Độ mờ hình nền ảnh",
                        valueText: "\(Int(theme.backgroundBlur))",
                        value: themeBinding.backgroundBlur,
                        range: 0...20
                    )

                    sliderRow(
                        title: "Lớp phủ làm dịu nền (dễ đọc chữ)",
                        valueText: "\(Int(theme.overlayDarkness * 100))%",
                        value: themeBinding.overlayDarkness,
                        range: 0...0.75
                    )

                    if !theme.enableLiquidGlass {
                        sliderRow(
                            title: "Độ đậm thẻ nội dung",
                            valueText: "\(Int(theme.cardOpacity * 100))%",
                            value: themeBinding.cardOpacity,
                            range: 0.72...1.0
                        )
                    }

                    sliderRow(
                        title: "Độ bo góc thẻ",
                        valueText: "\(Int(theme.cardCornerRadius))",
                        value: themeBinding.cardCornerRadius,
                        range: 12...28
                    )

                    Divider()

                    Toggle("Hiệu ứng trang trí nhẹ theo chủ đề", isOn: themeBinding.enableAmbientEffects)
                        .tint(theme.preset.accentColor)

                    Toggle("Bố cục gọn gàng (hiển thị nhiều việc hơn)", isOn: themeBinding.compactDensity)
                        .tint(theme.preset.accentColor)

                    Button("Khôi phục cấu hình chủ đề mặc định") {
                        viewModel.updatePreferences { $0.theme = ThemeConfiguration() }
                        viewModel.showToast("Đã khôi phục giao diện Kính lỏng mặc định")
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
        .navigationTitle("Chủ đề & Kính lỏng")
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
                .tint(theme.preset.accentColor)
        }
    }
}
