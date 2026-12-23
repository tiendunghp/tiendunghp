import SwiftUI

/// Presented immediately when tapping "+ Viết ghi chú" on the iPhone Home Screen Widget (nhacviec://quick-note)
struct QuickNoteModalView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var color: StickyNoteColor = .sunshine
    @State private var pinToWidget: Bool = true
    @State private var deadlinePreset: QuickDeadlinePreset = .none
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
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
                            .frame(minHeight: 140)
                            .focused($isFocused)
                    }
                }
                .padding(16)
                .background(color.backgroundColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Sticky Color selector
                HStack(spacing: 12) {
                    ForEach(StickyNoteColor.allCases) { option in
                        Button {
                            color = option
                        } label: {
                            Circle()
                                .fill(option.backgroundColor)
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle()
                                        .strokeBorder(color == option ? option.accentColor : Color.gray.opacity(0.3), lineWidth: color == option ? 3 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }

                Toggle(isOn: $pinToWidget) {
                    Label("Ghim ngay lên Widget màn hình chính", systemImage: "pin.fill")
                        .font(.subheadline.weight(.medium))
                }
                .tint(.indigo)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Kèm chuông báo hạn (tùy chọn)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(QuickDeadlinePreset.allCases) { preset in
                                Button {
                                    deadlinePreset = preset
                                } label: {
                                    Text(preset.rawValue)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            deadlinePreset == preset ? Color.indigo : Color(.secondarySystemBackground),
                                            in: Capsule()
                                        )
                                        .foregroundStyle(deadlinePreset == preset ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Spacer()
            }
            .padding(16)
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
                            deadlinePreset: deadlinePreset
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
