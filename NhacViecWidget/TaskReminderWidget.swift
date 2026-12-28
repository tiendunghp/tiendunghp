import SwiftUI
import WidgetKit
import AppIntents

struct TaskReminderEntry: TimelineEntry {
    let date: Date
    let tasks: [ReminderTask]
    let scheduledDayStarts: Set<Date>
    let completedToday: Int
    let totalToday: Int
    let focusCategory: ContextCategory?
    let accentColor: Color
}

struct TaskReminderTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskReminderEntry {
        let sample = AppGroupStore.sampleTasks()
        let cal = Calendar.current
        let dayStarts = Set(sample.map { cal.startOfDay(for: $0.dueDate) })
        return TaskReminderEntry(
            date: Date(),
            tasks: sample,
            scheduledDayStarts: dayStarts,
            completedToday: 2,
            totalToday: 5,
            focusCategory: nil,
            accentColor: .indigo
        )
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
        let prefs = AppGroupStore.shared.loadPreferences()
        let all = AppGroupStore.shared.loadTasks()
        let focus = prefs.activeFocusCategory
        let cal = Calendar.current

        let active = all
            .filter { !$0.isCompleted && !$0.isSomeday && (focus == nil || $0.contextCategory == focus) }
            .sorted {
                if $0.isOverdue != $1.isOverdue { return $0.isOverdue }
                if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
                return $0.priority.sortWeight > $1.priority.sortWeight
            }

        let scheduledDays = Set(active.map { cal.startOfDay(for: $0.dueDate) })

        let completedToday = all.filter { t in
            guard let c = t.completedAt else { return false }
            return cal.isDateInToday(c)
        }.count
        let dueTodayActive = active.filter { $0.isDueToday || $0.isOverdue }.count

        return TaskReminderEntry(
            date: Date(),
            tasks: active,
            scheduledDayStarts: scheduledDays,
            completedToday: completedToday,
            totalToday: completedToday + dueTodayActive,
            focusCategory: focus,
            accentColor: prefs.theme.preset.accentColor
        )
    }
}

struct TaskReminderWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TaskReminderEntry

    private var shortVietnameseDate: String {
        let cal = Calendar.current
        let weekdayNames = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"]
        let wd = cal.component(.weekday, from: entry.date)
        let day = cal.component(.day, from: entry.date)
        let month = cal.component(.month, from: entry.date)
        return "\(weekdayNames[max(0, min(6, wd - 1))]), \(day)/\(month)"
    }

    private var dayMonthOnly: String {
        let cal = Calendar.current
        return "\(cal.component(.day, from: entry.date))/\(cal.component(.month, from: entry.date))"
    }

    private var todayProgress: Double {
        guard entry.totalToday > 0 else { return 0 }
        return min(1.0, Double(entry.completedToday) / Double(entry.totalToday))
    }

    var body: some View {
        switch family {
        case .systemSmall:
            smallCalendarAndFocusView
        case .systemMedium:
            mediumCalendarAndTasksView
        case .systemLarge:
            largeTasksAndCalendarView
        case .accessoryCircular:
            lockCalendarProgressCircle
        case .accessoryRectangular:
            lockCalendarAndReminderRectangular
        case .accessoryInline:
            lockCalendarInline
        default:
            mediumCalendarAndTasksView
        }
    }

    // Small Home Screen Widget: Today's date + Top 1 Focus task + interactive check button
    private var smallCalendarAndFocusView: some View {
        let top = entry.tasks.first
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10, weight: .bold))
                    Text(shortVietnameseDate)
                        .font(.system(size: 10, weight: .heavy))
                }
                .foregroundStyle(entry.accentColor)
                Spacer()
                Link(destination: DeepLink.quickTask.url) {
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
                    HStack(spacing: 5) {
                        Image(systemName: "circle")
                            .font(.caption.weight(.bold))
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
                Image(systemName: "calendar.badge.checkmark")
                    .font(.title2)
                    .foregroundStyle(entry.accentColor)
                Text("Chưa có nhắc việc")
                    .font(.caption.weight(.bold))
                Text("Chạm + để tạo mới")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(13)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }

    // Medium Home Screen Widget: Today Calendar badge + 3 scheduled reminders + quick Voice & Add buttons
    private var mediumCalendarAndTasksView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.caption.weight(.bold))
                    Text("\(shortVietnameseDate) • \(entry.tasks.count) việc")
                        .font(.caption.weight(.heavy))
                }
                .foregroundStyle(entry.accentColor)

                Spacer()

                Link(destination: DeepLink.voiceCapture.url) {
                    Image(systemName: "mic.fill")
                        .font(.caption.weight(.bold))
                        .padding(6)
                        .background(entry.accentColor.opacity(0.14), in: Circle())
                        .foregroundStyle(entry.accentColor)
                }

                Link(destination: DeepLink.quickTask.url) {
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
                    Image(systemName: "calendar.badge.plus")
                        .font(.title2)
                        .foregroundStyle(entry.accentColor)
                    Text("Chưa có công việc nào")
                        .font(.caption.weight(.bold))
                    Text("Chạm \"+ Thêm\" hoặc Micro để tạo nhắc việc")
                        .font(.caption2)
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

    // Large Home Screen Widget: Tasks ON TOP + 7-day Calendar Strip with red dots BELOW + progress ring
    private var largeTasksAndCalendarView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lịch & Nhắc việc • \(shortVietnameseDate)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(entry.accentColor)
                    Text(entry.totalToday > 0 ? "Hôm nay: \(entry.completedToday)/\(entry.totalToday) việc" : "Hôm nay chưa có việc đến hạn")
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                }
                Spacer()
                ZStack {
                    Circle().stroke(Color.gray.opacity(0.2), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: todayProgress)
                        .stroke(entry.accentColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(todayProgress * 100))%")
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                }
                .frame(width: 40, height: 40)
            }

            // Công việc hiển thị LÊN TRÊN
            if entry.tasks.isEmpty {
                VStack(spacing: 5) {
                    Image(systemName: "checklist")
                        .font(.title3)
                        .foregroundStyle(entry.accentColor)
                    Text("Chưa có công việc cần làm")
                        .font(.caption.weight(.semibold))
                    Text("Tạo nhắc việc để tự động đồng bộ lên lịch bên dưới.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                VStack(spacing: 6) {
                    ForEach(entry.tasks.prefix(4)) { task in
                        taskRow(task)
                    }
                }
            }

            // Lịch tuần có chấm đỏ hiển thị BÊN DƯỚI công việc
            miniWeekStrip

            Spacer(minLength: 0)

            HStack {
                Link(destination: DeepLink.voiceCapture.url) {
                    Label("Giọng nói LTD", systemImage: "mic.fill")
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
                let dayStart = cal.startOfDay(for: day)
                let isToday = cal.isDate(day, inSameDayAs: today)
                let hasTask = entry.scheduledDayStarts.contains(dayStart)
                let wd = cal.component(.weekday, from: day)
                let dayNum = cal.component(.day, from: day)
                VStack(spacing: 2) {
                    Text(weekdayNames[max(0, min(6, wd - 1))])
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(isToday ? .white : .secondary)
                    Text("\(dayNum)")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundStyle(isToday ? .white : .primary)
                    Circle()
                        .fill(hasTask ? (isToday ? Color.white : Color.red) : Color.clear)
                        .frame(width: 4.5, height: 4.5)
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

    // Lock Screen Circular: Calendar day + progress ring
    private var lockCalendarProgressCircle: some View {
        let dayNum = Calendar.current.component(.day, from: entry.date)
        return Gauge(value: todayProgress) {
            Text("Ng \(dayNum)")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Text("\(dayNum)")
                    .font(.caption.weight(.heavy).monospacedDigit())
                Text("\(entry.tasks.count)v")
                    .font(.system(size: 9, weight: .bold).monospacedDigit())
            }
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(for: .widget) { Color.clear }
    }

    // Lock Screen Rectangular: Calendar date + next reminder + progress bar
    private var lockCalendarAndReminderRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "calendar")
                Text("\(shortVietnameseDate) • \(entry.tasks.count) việc")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
            }
            if let top = entry.tasks.first {
                HStack(spacing: 4) {
                    Text(top.dueDate, style: .time)
                        .font(.caption2.weight(.bold))
                    Text(top.title)
                        .font(.caption2)
                        .lineLimit(1)
                }
            } else {
                Text("Chưa có việc sắp đến hạn")
                    .font(.caption2)
                    .lineLimit(1)
            }
            ProgressView(value: todayProgress)
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    // Lock Screen Inline (above clock): Date + next reminder
    private var lockCalendarInline: some View {
        if let top = entry.tasks.first {
            Label("\(dayMonthOnly) • \(top.title)", systemImage: "calendar.badge.clock")
        } else {
            Label("\(dayMonthOnly) • Không có việc gấp", systemImage: "calendar")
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
        .configurationDisplayName("Lịch & Nhắc việc")
        .description("Đồng bộ trực tiếp lịch ngày + chấm đỏ và danh sách nhắc việc cho cả Màn hình chính (Nhỏ/Vừa/Lớn) và Màn hình khóa.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}
