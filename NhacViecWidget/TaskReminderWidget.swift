import SwiftUI
import WidgetKit
import AppIntents

struct TaskReminderEntry: TimelineEntry {
    let date: Date
    let tasks: [ReminderTask]
    let completedToday: Int
    let totalToday: Int
    let focusCategory: ContextCategory?
    let accentColor: Color
}

struct TaskReminderTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskReminderEntry {
        let sample = AppGroupStore.sampleTasks()
        return TaskReminderEntry(date: Date(), tasks: sample, completedToday: 2, totalToday: 5, focusCategory: nil, accentColor: .indigo)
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
        let prefs = AppGroupStore.shared.loadPreferences()
        let all = AppGroupStore.shared.loadTasks()
        let focus = prefs.activeFocusCategory

        let active = all
            .filter { !$0.isCompleted && !$0.isSomeday && (focus == nil || $0.contextCategory == focus) }
            .sorted {
                if $0.isOverdue != $1.isOverdue { return $0.isOverdue }
                if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
                return $0.priority.sortWeight > $1.priority.sortWeight
            }

        let completedToday = all.filter { t in
            guard let c = t.completedAt else { return false }
            return Calendar.current.isDateInToday(c)
        }.count
        let dueTodayActive = active.filter { $0.isDueToday || $0.isOverdue }.count

        return TaskReminderEntry(
            date: Date(),
            tasks: active,
            completedToday: completedToday,
            totalToday: max(1, completedToday + dueTodayActive),
            focusCategory: focus,
            accentColor: prefs.theme.preset.accentColor
        )
    }
}

struct TaskReminderWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TaskReminderEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallTopFocusView
        case .systemMedium:
            mediumScheduleView
        case .systemLarge:
            largeWeekAndProgressView
        case .accessoryCircular:
            lockProgressCircle
        case .accessoryRectangular:
            lockProgressRectangular
        default:
            mediumScheduleView
        }
    }

    // Small Widget: Top 1 Focus task + interactive circle check button!
    private var smallTopFocusView: some View {
        let top = entry.tasks.first
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("TẬP TRUNG SỐ 1", systemImage: "target")
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundStyle(entry.accentColor)
                Spacer()
                Link(destination: DeepLink.quickNote.url) {
                    Image(systemName: "plus.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(entry.accentColor)
                }
            }

            if let top {
                Spacer(minLength: 0)
                Text(top.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(3)

                HStack(spacing: 4) {
                    Text(top.dueDate, style: .time)
                    Text("•")
                    Text(top.energyLevel.shortTitle)
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(top.isOverdue ? .red : .secondary)

                Spacer(minLength: 0)

                Button(intent: ToggleTaskCompletionIntent(taskID: top.id.uuidString)) {
                    HStack(spacing: 6) {
                        Image(systemName: "circle")
                            .font(.subheadline.weight(.bold))
                        Text("Đánh dấu xong")
                            .font(.caption2.weight(.bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(entry.accentColor.opacity(0.16), in: Capsule())
                    .foregroundStyle(entry.accentColor)
                }
                .buttonStyle(.plain)
            } else {
                Spacer()
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                Text("Hoàn thành xuất sắc!")
                    .font(.caption.weight(.bold))
                Spacer()
            }
        }
        .padding(13)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }

    // Medium Widget: 3 scheduled tasks + quick "+" open keyboard button
    private var mediumScheduleView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(
                    entry.focusCategory.map { "Tập trung: \($0.title)" } ?? "Nhắc việc (\(entry.tasks.count))",
                    systemImage: "bell.badge.fill"
                )
                .font(.subheadline.weight(.bold))
                .foregroundStyle(entry.accentColor)

                Spacer()

                Link(destination: DeepLink.voiceCapture.url) {
                    Image(systemName: "mic.fill")
                        .font(.caption.weight(.bold))
                        .padding(6)
                        .background(entry.accentColor.opacity(0.14), in: Circle())
                        .foregroundStyle(entry.accentColor)
                }

                Link(destination: DeepLink.quickNote.url) {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                        Text("Thêm")
                    }
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(entry.accentColor, in: Capsule())
                    .foregroundStyle(.white)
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
                    ForEach(entry.tasks.prefix(3)) { task in
                        taskRow(task)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }

    // Large Widget: 7-day mini week calendar + daily circular progress + task list
    private var largeWeekAndProgressView: some View {
        let progress = min(1.0, Double(entry.completedToday) / Double(max(1, entry.totalToday)))
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nhắc Việc cho Lê Tiến Dũng")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(entry.accentColor)
                    Text("Tiến độ hôm nay: \(entry.completedToday)/\(entry.totalToday) việc")
                        .font(.subheadline.weight(.bold))
                }
                Spacer()
                ZStack {
                    Circle().stroke(Color.gray.opacity(0.2), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(entry.accentColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                }
                .frame(width: 40, height: 40)
            }

            // Mini 7-day calendar strip
            miniWeekStrip

            VStack(spacing: 6) {
                ForEach(entry.tasks.prefix(4)) { task in
                    taskRow(task)
                }
            }

            Spacer(minLength: 0)

            HStack {
                Link(destination: DeepLink.quickNote.url) {
                    Label("Viết ghi chú nhanh", systemImage: "square.and.pencil")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(entry.accentColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(entry.accentColor)
                }
                Spacer()
                Link(destination: DeepLink.quickTask.url) {
                    Label("+ Tạo nhắc việc", systemImage: "plus")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(entry.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }

    private var miniWeekStrip: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: entry.date)
        let weekdayNames = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"]
        let days = (-2...4).compactMap { cal.date(byAdding: .day, value: $0, to: today) }

        return HStack(spacing: 4) {
            ForEach(days, id: \.self) { day in
                let isToday = cal.isDate(day, inSameDayAs: today)
                let wd = cal.component(.weekday, from: day)
                let dayNum = cal.component(.day, from: day)
                VStack(spacing: 2) {
                    Text(weekdayNames[max(0, min(6, wd - 1))])
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(isToday ? .white : .secondary)
                    Text("\(dayNum)")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundStyle(isToday ? .white : .primary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(isToday ? entry.accentColor : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }

    private func taskRow(_ task: ReminderTask) -> some View {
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
                            Text("•")
                            Text(task.dueDate, style: .relative)
                        }
                        .font(.caption2)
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

    // Lock Screen progress circle (e.g. 4/6)
    private var lockProgressCircle: some View {
        let progress = min(1.0, Double(entry.completedToday) / Double(max(1, entry.totalToday)))
        return Gauge(value: progress) {
            Text("Việc")
        } currentValueLabel: {
            Text("\(entry.completedToday)/\(entry.totalToday)")
                .font(.caption2.weight(.bold).monospacedDigit())
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(for: .widget) { Color.clear }
    }

    private var lockProgressRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Tiến độ: \(entry.completedToday)/\(entry.totalToday) việc")
                .font(.caption.weight(.bold))
            if let top = entry.tasks.first {
                Text(top.title)
                    .font(.caption2)
                    .lineLimit(1)
            }
            ProgressView(value: min(1.0, Double(entry.completedToday) / Double(max(1, entry.totalToday))))
        }
        .containerBackground(for: .widget) { Color.clear }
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
        .description("Nhỏ: 1 việc tập trung số 1 + tick trực tiếp • Vừa: 3 việc + nút thêm nhanh • Lớn: Lịch tuần + vòng tiến độ • Màn hình khóa.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}
