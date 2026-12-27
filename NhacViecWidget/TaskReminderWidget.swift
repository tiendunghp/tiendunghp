import SwiftUI
import WidgetKit
import AppIntents

struct TaskReminderEntry: TimelineEntry {
    let date: Date
    let tasks: [ReminderTask]
    let totalActiveCount: Int
}

struct TaskReminderTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskReminderEntry {
        let sample = AppGroupStore.sampleTasks()
        return TaskReminderEntry(date: Date(), tasks: sample, totalActiveCount: sample.count)
    }

    func getSnapshot(in context: Context, completion: @escaping (TaskReminderEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TaskReminderEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> TaskReminderEntry {
        AppGroupStore.shared.seedIfNeeded()
        let active = AppGroupStore.shared.loadTasks()
            .filter { !$0.isCompleted }
            .sorted { $0.dueDate < $1.dueDate }
        return TaskReminderEntry(date: Date(), tasks: active, totalActiveCount: active.count)
    }
}

struct TaskReminderWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TaskReminderEntry

    private var maxRows: Int {
        family == .systemLarge ? 6 : 3
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label("Nhắc việc (\(entry.totalActiveCount))", systemImage: "bell.badge.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.indigo)

                Spacer()

                Link(destination: DeepLink.quickNote.url) {
                    Label("Ghi chú", systemImage: "square.and.pencil")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.16), in: Capsule())
                        .foregroundStyle(.orange)
                }

                Link(destination: DeepLink.quickTask.url) {
                    Image(systemName: "plus.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.indigo)
                }
            }

            if entry.tasks.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(.green)
                    Text("Hoàn thành hết công việc!")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 6) {
                    ForEach(entry.tasks.prefix(maxRows)) { task in
                        HStack(spacing: 8) {
                            Button(intent: ToggleTaskCompletionIntent(taskID: task.id.uuidString)) {
                                Image(systemName: "circle")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(task.priority.color)
                            }
                            .buttonStyle(.plain)

                            Link(destination: DeepLink.task(task.id).url) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(task.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        HStack(spacing: 4) {
                                            Text(task.dueDate, style: .time)
                                                .font(.caption2)
                                            Text("•")
                                                .font(.caption2)
                                            Text(task.dueDate, style: .relative)
                                                .font(.caption2.weight(.medium))
                                        }
                                        .foregroundStyle(task.isOverdue ? .red : .secondary)
                                    }
                                    Spacer(minLength: 4)
                                }
                            }

                            if task.isOverdue {
                                Button(intent: SnoozeTaskIntent(taskID: task.id.uuidString, minutes: 15)) {
                                    Text("+15p")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color.orange.opacity(0.18), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
}

struct TaskReminderWidget: Widget {
    let kind = "TaskReminderWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TaskReminderTimelineProvider()) { entry in
            TaskReminderWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Nhắc việc tương tác")
        .description("Xem hạn chót, đánh dấu hoàn thành hoặc báo lại thêm 15 phút ngay trên màn hình chính.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
