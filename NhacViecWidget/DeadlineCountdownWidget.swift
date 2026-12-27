import SwiftUI
import WidgetKit

struct DeadlineCountdownEntry: TimelineEntry {
    let date: Date
    let nextTask: ReminderTask?
}

struct DeadlineCountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> DeadlineCountdownEntry {
        DeadlineCountdownEntry(date: Date(), nextTask: AppGroupStore.sampleTasks().first)
    }

    func getSnapshot(in context: Context, completion: @escaping (DeadlineCountdownEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DeadlineCountdownEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 10, to: Date()) ?? Date().addingTimeInterval(600)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> DeadlineCountdownEntry {
        AppGroupStore.shared.seedIfNeeded()
        let next = AppGroupStore.shared.loadTasks()
            .filter { !$0.isCompleted }
            .sorted { $0.dueDate < $1.dueDate }
            .first
        return DeadlineCountdownEntry(date: Date(), nextTask: next)
    }
}

struct DeadlineCountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DeadlineCountdownEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallCountdown
        case .accessoryCircular:
            circularLockScreen
        case .accessoryRectangular:
            rectangularLockScreen
        case .accessoryInline:
            inlineLockScreen
        default:
            smallCountdown
        }
    }

    private var smallCountdown: some View {
        let task = entry.nextTask
        let isOverdue = task?.isOverdue ?? false

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: isOverdue ? "exclamationmark.triangle.fill" : "alarm.fill")
                    .font(.subheadline)
                    .foregroundStyle(isOverdue ? .red : .orange)
                Text(isOverdue ? "QUÁ HẠN" : "SẮP ĐẾN HẠN")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(isOverdue ? .red : .orange)
                Spacer()
            }

            if let task {
                Text(task.dueDate, style: .timer)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(isOverdue ? .red : .primary)
                    .minimumScaleFactor(0.7)

                Text(task.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Spacer(minLength: 0)

                HStack {
                    Text(task.dueDate, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "bell.and.waves.left.and.right.fill")
                        .font(.caption2)
                        .foregroundStyle(.indigo)
                }
            } else {
                Text("Không có hạn gấp")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("Mọi việc đã xong")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .widgetURL(task.map { DeepLink.task($0.id).url } ?? DeepLink.quickTask.url)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: isOverdue
                    ? [Color.red.opacity(0.18), Color(.systemBackground)]
                    : [Color.indigo.opacity(0.14), Color(.systemBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var circularLockScreen: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Image(systemName: "alarm.fill")
                    .font(.caption2)
                if let task = entry.nextTask {
                    Text(task.dueDate, style: .timer)
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .minimumScaleFactor(0.6)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Xong")
                        .font(.caption2.weight(.bold))
                }
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var rectangularLockScreen: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let task = entry.nextTask {
                HStack(spacing: 4) {
                    Image(systemName: "alarm.fill")
                    Text(task.dueDate, style: .timer)
                        .font(.caption.weight(.bold).monospacedDigit())
                }
                Text(task.title)
                    .font(.caption2.weight(.medium))
                    .lineLimit(2)
            } else {
                Text("Nhắc Việc")
                    .font(.caption.weight(.bold))
                Text("Không có hạn gấp")
                    .font(.caption2)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var inlineLockScreen: some View {
        if let task = entry.nextTask {
            Label("\(task.title)", systemImage: "alarm.fill")
        } else {
            Label("Không có hạn gấp", systemImage: "checkmark.circle")
        }
    }
}

struct DeadlineCountdownWidget: Widget {
    let kind = "DeadlineCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DeadlineCountdownProvider()) { entry in
            DeadlineCountdownWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Đếm ngược hạn chót")
        .description("Hiển thị đồng hồ đếm ngược đến hạn chót gần nhất trên màn hình chính và màn hình khóa.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}
