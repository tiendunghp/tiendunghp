import SwiftUI

/// Mở ngay lập tức khi chạm "Viết ngay" trên Tiện ích màn hình chính (nhacviec://quick-note)
struct QuickNoteModalView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var color: StickyNoteColor = .sunshine
    @State private var pinToWidget: Bool = true
    @State private var selectedPreset: QuickDeadlinePreset? = nil
    @State private var isCustomDateEnabled: Bool = false
    @State private var customDueDate: Date = Date().addingTimeInterval(3600)
    @FocusState private var isFocused: Bool

    private var effectiveScheduledDate: Date? {
        if isCustomDateEnabled { return customDueDate }
        return selectedPreset?.targetDate()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Tiêu đề (tùy chọn)", text: $title)
                            .font(.headline)
                            .foregroundStyle(color.inkColor)

                        Divider()

                        ZStack(alignment: .topLeading) {
                            if content.isEmpty {
                                Text("Viết ghi chú nhanh ngay tại đây...")
                                    .foregroundStyle(color.inkColor.opacity(0.45))
                                    .padding(.top, 8)
                                    .padding(.leading, 4)
                            }
                            TextEditor(text: $content)
                                .font(.body)
                                .foregroundStyle(color.inkColor)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 130)
                                .focused($isFocused)
                        }
                    }
                    .padding(16)
                    .background(color.backgroundColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    HStack {
                        StickyColorMenuButton(selectedColor: $color)
                        Spacer()
                        Toggle(isOn: $pinToWidget) {
                            Label("Ghim màn hình", systemImage: "pin.fill")
                                .font(.caption.weight(.semibold))
                        }
                        .fixedSize()
                        .tint(.indigo)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Hẹn ngày giờ báo chuông (tùy chọn)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        isCustomDateEnabled.toggle()
                                        if isCustomDateEnabled {
                                            selectedPreset = nil
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "calendar.badge.clock")
                                        Text(isCustomDateEnabled ? customDueDate.formatted(date: .numeric, time: .shortened) : "Chọn ngày giờ")
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        isCustomDateEnabled ? Color.indigo : Color(.secondarySystemBackground),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(isCustomDateEnabled ? .white : .primary)
                                }
                                .buttonStyle(.plain)

                                ForEach(QuickDeadlinePreset.allCases) { preset in
                                    let active = !isCustomDateEnabled && selectedPreset == preset
                                    Button {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            isCustomDateEnabled = false
                                            selectedPreset = (selectedPreset == preset) ? nil : preset
                                        }
                                    } label: {
                                        Text(preset.rawValue)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(
                                                active ? Color.indigo : Color(.secondarySystemBackground),
                                                in: Capsule()
                                            )
                                            .foregroundStyle(active ? .white : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if isCustomDateEnabled {
                            DatePicker(
                                "Chọn ngày và giờ nhắc",
                                selection: $customDueDate,
                                in: Date()...,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .datePickerStyle(.compact)
                            .padding(.top, 4)
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Ghi chú nhanh")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        viewModel.saveQuickHomeNote(
                            title: title,
                            content: content,
                            color: color,
                            pinToWidget: pinToWidget,
                            scheduledDate: effectiveScheduledDate
                        )
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    isFocused = true
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
