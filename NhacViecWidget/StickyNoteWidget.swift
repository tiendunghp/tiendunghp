import SwiftUI
import WidgetKit
import AppIntents

struct StickyNoteEntry: TimelineEntry {
    let date: Date
    let pinnedNotes: [StickyNote]
    let selectedIndex: Int

    var activeNote: StickyNote? {
        guard !pinnedNotes.isEmpty else { return nil }
        let safeIdx = max(0, min(selectedIndex, pinnedNotes.count - 1))
        return pinnedNotes[safeIdx]
    }
}

struct StickyNoteTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> StickyNoteEntry {
        StickyNoteEntry(date: Date(), pinnedNotes: AppGroupStore.sampleNotes(), selectedIndex: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (StickyNoteEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StickyNoteEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> StickyNoteEntry {
        AppGroupStore.shared.seedIfNeeded()
        let pinned = AppGroupStore.shared.pinnedNotes()
        let idx = AppGroupStore.shared.selectedWidgetNoteIndex
        return StickyNoteEntry(date: Date(), pinnedNotes: pinned, selectedIndex: idx)
    }
}

struct StickyNoteWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StickyNoteEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallStickyView
        case .systemMedium:
            mediumStickyView
        case .systemLarge:
            largeStickyBoardView
        case .accessoryRectangular:
            lockScreenNoteView
        default:
            smallStickyView
        }
    }

    private var smallStickyView: some View {
        let note = entry.activeNote
        let theme = note?.color ?? .sunshine

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "pin.fill")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(theme.accentColor)
                Text(note?.displayTitle ?? "Ghi chú nhanh")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(theme.inkColor)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Link(destination: DeepLink.quickNote.url) {
                    Image(systemName: "square.and.pencil")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(5)
                        .background(theme.accentColor, in: Circle())
                }
            }

            if let note {
                Link(destination: DeepLink.note(note.id).url) {
                    Text(note.content)
                        .font(.caption)
                        .foregroundStyle(theme.inkColor.opacity(0.88))
                        .lineLimit(5)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            } else {
                Link(destination: DeepLink.quickNote.url) {
                    Text("Chạm để viết ghi chú đầu tiên ngay trên màn hình chính...")
                        .font(.caption)
                        .foregroundStyle(theme.inkColor.opacity(0.6))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }

            if entry.pinnedNotes.count > 1 {
                HStack {
                    Button(intent: CyclePinnedNoteIntent(delta: -1)) {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.caption)
                            .foregroundStyle(theme.accentColor)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\((entry.selectedIndex % entry.pinnedNotes.count) + 1)/\(entry.pinnedNotes.count)")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(theme.accentColor)

                    Spacer()

                    Button(intent: CyclePinnedNoteIntent(delta: 1)) {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.caption)
                            .foregroundStyle(theme.accentColor)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            theme.backgroundColor
        }
    }

    private var mediumStickyView: some View {
        let note = entry.activeNote
        let theme = note?.color ?? .sunshine

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "pin.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.accentColor)
                    Text(note?.displayTitle ?? "Bảng ghi chú nhanh")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.inkColor)
                        .lineLimit(1)
                }

                Spacer()

                if entry.pinnedNotes.count > 1 {
                    HStack(spacing: 6) {
                        Button(intent: CyclePinnedNoteIntent(delta: -1)) {
                            Image(systemName: "chevron.left")
                                .font(.caption2.weight(.bold))
                                .padding(5)
                                .background(Color.white.opacity(0.65), in: Circle())
                                .foregroundStyle(theme.accentColor)
                        }
                        .buttonStyle(.plain)

                        Text("\((entry.selectedIndex % entry.pinnedNotes.count) + 1)/\(entry.pinnedNotes.count)")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .foregroundStyle(theme.accentColor)

                        Button(intent: CyclePinnedNoteIntent(delta: 1)) {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.bold))
                                .padding(5)
                                .background(Color.white.opacity(0.65), in: Circle())
                                .foregroundStyle(theme.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Link(destination: DeepLink.quickNote.url) {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.pencil")
                        Text("Viết ngay")
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(theme.accentColor, in: Capsule())
                }
            }

            if let note {
                Link(destination: DeepLink.note(note.id).url) {
                    Text(note.content)
                        .font(.subheadline)
                        .foregroundStyle(theme.inkColor.opacity(0.9))
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            } else {
                Link(destination: DeepLink.quickNote.url) {
                    Text("Chạm \"Viết ngay\" để tạo ghi chú dính màu hiển thị tại đây.")
                        .font(.subheadline)
                        .foregroundStyle(theme.inkColor.opacity(0.65))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            theme.backgroundColor
        }
    }

    private var largeStickyBoardView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Ghi chú ghim (\(entry.pinnedNotes.count))", systemImage: "note.text")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer()
                Link(destination: DeepLink.quickNote.url) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Viết ghi chú")
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.indigo, in: Capsule())
                }
            }

            let notes = Array(entry.pinnedNotes.prefix(4))
            if notes.isEmpty {
                Link(destination: DeepLink.quickNote.url) {
                    VStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                            .font(.largeTitle)
                            .foregroundStyle(.indigo)
                        Text("Chạm để viết ghi chú đầu tiên")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(notes) { note in
                        Link(destination: DeepLink.note(note.id).url) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(note.displayTitle)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(note.color.inkColor)
                                    .lineLimit(1)
                                Text(note.content)
                                    .font(.caption2)
                                    .foregroundStyle(note.color.inkColor.opacity(0.85))
                                    .lineLimit(5)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                            .background(note.color.backgroundColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(.systemBackground)
        }
    }

    private var lockScreenNoteView: some View {
        let note = entry.activeNote
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "pin.fill")
                Text(note?.displayTitle ?? "Ghi chú nhanh")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
            }
            Text(note?.content ?? "Chạm để viết ghi chú nhanh")
                .font(.caption2)
                .lineLimit(2)
        }
        .widgetURL(note.map { DeepLink.note($0.id).url } ?? DeepLink.quickNote.url)
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct StickyNoteWidget: Widget {
    let kind = "StickyNoteWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StickyNoteTimelineProvider()) { entry in
            StickyNoteWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Ghi chú dính màu")
        .description("Xem nhiều ghi chú ghim trên màn hình chính, lật qua lại trực tiếp và chạm 1 lần để viết ghi chú mới.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}
