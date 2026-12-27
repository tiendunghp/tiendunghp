import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 1. Smart Next Task Widget ("Đoán việc tiếp theo" theo giờ trong ngày + StandBy Mode)

struct SmartNextEntry: TimelineEntry {
    let date: Date
    let phaseTitle: String
    let phaseIcon: String
    let subtitle: String
    let tasks: [ReminderTask]
    let accentColor: Color
}

struct SmartNextProvider: TimelineProvider {
    func placeholder(in context: Context) -> SmartNextEntry {
        SmartNextEntry(date: Date(), phaseTitle: "Ưu tiên buổi sáng", phaseIcon: "sunrise.fill", subtitle: "3 việc quan trọng nhất", tasks: AppGroupStore.sampleTasks(), accentColor: .indigo)
    }

    func getSnapshot(in context: Context, completion: @escaping (SmartNextEntry) -> Void) {
        completion(loadEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SmartNextEntry>) -> Void) {
        let now = Date()
        let entry = loadEntry(for: now)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry(for date: Date) -> SmartNextEntry {
        AppGroupStore.shared.seedIfNeeded()
        let prefs = AppGroupStore.shared.loadPreferences()
        let active = AppGroupStore.shared.loadTasks().filter { !$0.isCompleted && !$0.isSomeday }
        let hour = Calendar.current.component(.hour, from: date)

        if hour >= 5 && hour < 12 {
            let morningTop = active.sorted { $0.priority.sortWeight > $1.priority.sortWeight }
            return SmartNextEntry(
                date: date,
                phaseTitle: "Ưu tiên buổi sáng",
                phaseIcon: "sunrise.fill",
                subtitle: "3 việc quan trọng nhất hôm nay",
                tasks: Array(morningTop.prefix(3)),
                accentColor: prefs.theme.preset.accentColor
            )
        } else if hour >= 12 && hour < 18 {
            let quickTasks = active.filter { $0.energyLevel == .quick || $0.estimatedMinutes <= 15 }
            let chosen = quickTasks.isEmpty ? active : quickTasks
            return SmartNextEntry(
                date: date,
                phaseTitle: "Việc nhẹ 5 phút buổi trưa",
                phaseIcon: "bolt.fill",
                subtitle: "Xử lý nhanh không tốn sức",
                tasks: Array(chosen.prefix(3)),
                accentColor: .teal
            )
        } else {
            let eveningOrTomorrow = active.sorted { $0.dueDate < $1.dueDate }
            return SmartNextEntry(
                date: date,
                phaseTitle: "Chuẩn bị cho ngày mai",
                phaseIcon: "moon.stars.fill",
                subtitle: "Rà soát thói quen trước khi ngủ",
                tasks: Array(eveningOrTomorrow.prefix(3)),
                accentColor: .purple
            )
        }
    }
}

struct SmartNextWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let entry: SmartNextEntry

    var body: some View {
        // StandBy Mode renders with showsWidgetContainerBackground == false on iOS 17+
        if !showsBackground {
            standByMinimalView
        } else if family == .systemSmall {
            smallStandByFriendlyView
        } else {
            mediumSmartStackView
        }
    }

    private var standByMinimalView: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(entry.phaseTitle, systemImage: entry.phaseIcon)
                .font(.caption.weight(.bold))
                .foregroundStyle(.orange)
            if let first = entry.tasks.first {
                Text(first.dueDate, style: .timer)
                    .font(.system(size: 32, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                Text(first.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
            } else {
                Text("Ngủ ngon!")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) { Color.black }
    }

    private var smallStandByFriendlyView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(entry.phaseTitle, systemImage: entry.phaseIcon)
                .font(.caption2.weight(.bold))
                .foregroundStyle(entry.accentColor)
                .lineLimit(1)

            if let first = entry.tasks.first {
                Text(first.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(3)
                Spacer(minLength: 0)
                HStack {
                    Text(first.dueDate, style: .time)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(intent: ToggleTaskCompletionIntent(taskID: first.id.uuidString)) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(entry.accentColor)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Text("Mọi việc đã gọn gàng!")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(13)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }

    private var mediumSmartStackView: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label(entry.phaseTitle, systemImage: entry.phaseIcon)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(entry.accentColor)
                Spacer()
                Text(entry.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if entry.tasks.isEmpty {
                Text("Bạn đã hoàn tất danh sách khung giờ này!")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ForEach(entry.tasks.prefix(3)) { task in
                    HStack(spacing: 8) {
                        Button(intent: ToggleTaskCompletionIntent(taskID: task.id.uuidString)) {
                            Image(systemName: "circle")
                                .foregroundStyle(entry.accentColor)
                        }
                        .buttonStyle(.plain)
                        Text(task.title)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        Text("\(task.estimatedMinutes)p")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }
}

struct SmartNextTaskWidget: Widget {
    let kind = "SmartNextTaskWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SmartNextProvider()) { entry in
            SmartNextWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Đoán việc tiếp theo & Chế độ chờ ngang")
        .description("Tự đổi gợi ý theo Sáng / Trưa / Tối và tự tối ưu giao diện tối giản khi sạc ngang (StandBy).")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - 2. Milestone Countdown Widget (Đếm ngược cột mốc + Thanh tiến độ)

struct MilestoneEntry: TimelineEntry {
    let date: Date
    let milestone: ReminderTask?
    let accentColor: Color
}

struct MilestoneProvider: TimelineProvider {
    func placeholder(in context: Context) -> MilestoneEntry {
        MilestoneEntry(date: Date(), milestone: AppGroupStore.sampleTasks().first(where: \.isMilestone), accentColor: .indigo)
    }

    func getSnapshot(in context: Context, completion: @escaping (MilestoneEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MilestoneEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [loadEntry()], policy: .after(next)))
    }

    private func loadEntry() -> MilestoneEntry {
        AppGroupStore.shared.seedIfNeeded()
        let prefs = AppGroupStore.shared.loadPreferences()
        let m = AppGroupStore.shared.loadTasks()
            .filter { !$0.isCompleted && $0.isMilestone }
            .sorted { $0.dueDate < $1.dueDate }
            .first
        return MilestoneEntry(date: Date(), milestone: m, accentColor: prefs.theme.preset.accentColor)
    }
}

struct MilestoneCountdownWidgetView: View {
    let entry: MilestoneEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("CỘT MỐC", systemImage: "flag.checkered")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(entry.accentColor)
                Spacer()
                if let m = entry.milestone {
                    Text("Còn \(max(0, m.daysUntilDue)) ngày")
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(entry.accentColor.opacity(0.15), in: Capsule())
                        .foregroundStyle(entry.accentColor)
                }
            }

            if let m = entry.milestone {
                Text(m.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)

                ProgressView(value: m.substepProgress)
                    .tint(entry.accentColor)

                HStack {
                    Text("Tiến độ: \(Int(m.substepProgress * 100))%")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(entry.accentColor)
                    Spacer()
                    Text("\(m.substeps.filter(\.isDone).count)/\(max(1, m.substeps.count)) bước nhỏ")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Chưa có cột mốc lớn")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Bật \"Đánh dấu là Cột mốc lớn\" trong nhắc việc để theo dõi tại đây.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }
}

struct MilestoneCountdownWidget: Widget {
    let kind = "MilestoneCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MilestoneProvider()) { entry in
            MilestoneCountdownWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Đếm ngược cột mốc")
        .description("Theo dõi số ngày còn lại đến mục tiêu lớn kèm thanh tiến độ các bước nhỏ đã hoàn thành.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - 3. Shared List Widget (Danh sách chia sẻ gia đình / cặp đôi tương tác trực tiếp)

struct SharedListEntry: TimelineEntry {
    let date: Date
    let list: SharedList?
    let accentColor: Color
}

struct SharedListProvider: TimelineProvider {
    func placeholder(in context: Context) -> SharedListEntry {
        SharedListEntry(date: Date(), list: AppGroupStore.sampleSharedLists().first, accentColor: .indigo)
    }

    func getSnapshot(in context: Context, completion: @escaping (SharedListEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SharedListEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .minute, value: 20, to: Date()) ?? Date().addingTimeInterval(1200)
        completion(Timeline(entries: [loadEntry()], policy: .after(next)))
    }

    private func loadEntry() -> SharedListEntry {
        AppGroupStore.shared.seedIfNeeded()
        let prefs = AppGroupStore.shared.loadPreferences()
        let first = AppGroupStore.shared.loadSharedLists().first
        return SharedListEntry(date: Date(), list: first, accentColor: prefs.theme.preset.accentColor)
    }
}

struct SharedListWidgetView: View {
    let entry: SharedListEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let list = entry.list {
                HStack {
                    Text("\(list.emoji) \(list.title)")
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(list.completedCount)/\(list.items.count)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(entry.accentColor)
                }

                ProgressView(value: list.progress)
                    .tint(entry.accentColor)

                ForEach(list.items.prefix(3)) { item in
                    Button(intent: ToggleSharedListItemIntent(listID: list.id.uuidString, itemID: item.id.uuidString)) {
                        HStack(spacing: 6) {
                            Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(item.isChecked ? .green : entry.accentColor)
                            Text(item.title)
                                .font(.caption2.weight(.medium))
                                .strikethrough(item.isChecked)
                                .foregroundStyle(item.isChecked ? .secondary : .primary)
                                .lineLimit(1)
                            Spacer()
                            if !item.assignee.isEmpty {
                                Text(item.assignee)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Text("Chưa có danh sách chia sẻ")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(for: .widget) { Color(.systemBackground) }
    }
}

struct SharedListWidget: Widget {
    let kind = "SharedListWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedListProvider()) { entry in
            SharedListWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Danh sách chia sẻ")
        .description("Tick mua đồ siêu thị hoặc đồ du lịch chung ngay trên màn hình chính.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
