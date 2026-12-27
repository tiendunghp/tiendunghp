import SwiftUI

/// Single compact multi-color button that pops open a dropdown palette of all 6 sticky note colors.
struct StickyColorMenuButton: View {
    @Binding var selectedColor: StickyNoteColor
    var showLabel: Bool = true
    @State private var isPickerPresented: Bool = false

    private let rainbowColors: [Color] = [
        StickyNoteColor.sunshine.accentColor,
        StickyNoteColor.peach.accentColor,
        StickyNoteColor.rose.accentColor,
        StickyNoteColor.lavender.accentColor,
        StickyNoteColor.sky.accentColor,
        StickyNoteColor.mint.accentColor,
        StickyNoteColor.sunshine.accentColor
    ]

    var body: some View {
        Button {
            isPickerPresented.toggle()
        } label: {
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(
                            AngularGradient(
                                gradient: Gradient(colors: rainbowColors),
                                center: .center
                            )
                        )
                        .frame(width: 26, height: 26)

                    Circle()
                        .fill(selectedColor.backgroundColor)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white, lineWidth: 1.5)
                        )
                }

                if showLabel {
                    Text(selectedColor.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(selectedColor.inkColor)
                        .lineLimit(1)
                }

                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(selectedColor.accentColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.75), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Chọn màu ghi chú: \(selectedColor.title)")
        .popover(isPresented: $isPickerPresented, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Chọn màu ghi chú")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.fixed(118)), GridItem(.fixed(118))], spacing: 8) {
                    ForEach(StickyNoteColor.allCases) { option in
                        let isSelected = selectedColor == option
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedColor = option
                            }
                            isPickerPresented = false
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(option.backgroundColor)
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(option.accentColor, lineWidth: isSelected ? 2.5 : 1)
                                    )
                                Text(option.title)
                                    .font(.caption.weight(isSelected ? .bold : .medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(option.accentColor)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .background(
                                isSelected ? option.backgroundColor.opacity(0.55) : Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(14)
            .presentationCompactAdaptation(.popover)
        }
    }
}
