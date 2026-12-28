import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct SavedHomeLocation: Codable, Equatable {
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double = 150
    var label: String = "Nhà của tôi"
    var wifiName: String = ""
}

struct AppPreferences: Codable, Equatable {
    var defaultSound: AlarmSoundOption = .gentleChime
    var defaultSnoozeMinutes: Int = 10
    var defaultAdvanceAlerts: [AdvanceReminder] = [.fifteenMinutes, .oneHour]
    var defaultTimeSensitive: Bool = true
    var autoStartLiveActivity: Bool = true
    var enableHaptics: Bool = true
    var enableCompletionSound: Bool = true
    var sundaySomedayReviewEnabled: Bool = true
    var activeFocusCategory: ContextCategory? = nil
    var theme: ThemeConfiguration = ThemeConfiguration()
    var homeLocation: SavedHomeLocation? = nil

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        defaultSound = try c.decodeIfPresent(AlarmSoundOption.self, forKey: .defaultSound) ?? .gentleChime
        defaultSnoozeMinutes = try c.decodeIfPresent(Int.self, forKey: .defaultSnoozeMinutes) ?? 10
        defaultAdvanceAlerts = try c.decodeIfPresent([AdvanceReminder].self, forKey: .defaultAdvanceAlerts) ?? [.fifteenMinutes, .oneHour]
        defaultTimeSensitive = try c.decodeIfPresent(Bool.self, forKey: .defaultTimeSensitive) ?? true
        autoStartLiveActivity = try c.decodeIfPresent(Bool.self, forKey: .autoStartLiveActivity) ?? true
        enableHaptics = try c.decodeIfPresent(Bool.self, forKey: .enableHaptics) ?? true
        enableCompletionSound = try c.decodeIfPresent(Bool.self, forKey: .enableCompletionSound) ?? true
        sundaySomedayReviewEnabled = try c.decodeIfPresent(Bool.self, forKey: .sundaySomedayReviewEnabled) ?? true
        activeFocusCategory = try c.decodeIfPresent(ContextCategory.self, forKey: .activeFocusCategory)
        theme = try c.decodeIfPresent(ThemeConfiguration.self, forKey: .theme) ?? ThemeConfiguration()
        homeLocation = try c.decodeIfPresent(SavedHomeLocation.self, forKey: .homeLocation)
    }
}

final class AppGroupStore {
    static let appGroupID = "group.com.tiendunghp.nhacviec"
    static let shared = AppGroupStore()

    private let baseDirectory: URL
    private let defaults: UserDefaults
    private let queue = DispatchQueue(label: "com.tiendunghp.nhacviec.store", qos: .userInitiated)
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private let selectedNoteIndexKey = "widget_selected_pinned_note_index"
    private let seededFlagKey = "did_seed_initial_content_v2"

    init(directory: URL? = nil, defaults: UserDefaults? = nil) {
        if let directory {
            self.baseDirectory = directory
        } else if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) {
            self.baseDirectory = groupURL
        } else {
            self.baseDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
        }

        self.defaults = defaults ?? UserDefaults(suiteName: Self.appGroupID) ?? .standard

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec

        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }

    private var tasksURL: URL { baseDirectory.appendingPathComponent("tasks.json") }
    private var notesURL: URL { baseDirectory.appendingPathComponent("notes.json") }
    private var prefsURL: URL { baseDirectory.appendingPathComponent("preferences.json") }
    private var sharedListsURL: URL { baseDirectory.appendingPathComponent("shared_lists.json") }
    private var productivityURL: URL { baseDirectory.appendingPathComponent("productivity.json") }
    private var plansURL: URL { baseDirectory.appendingPathComponent("action_plans.json") }
    private var recentSuggestionsURL: URL { baseDirectory.appendingPathComponent("recent_ltd_suggestions.json") }
    var customBackgroundPhotoURL: URL { baseDirectory.appendingPathComponent("custom_background.jpg") }

    // MARK: - Clean-Slate Setup (No auto-generated tasks/notes/plans)

    /// Intentionally does not auto-generate sample notes, tasks, or plans so the user sets up everything from scratch.
    func seedIfNeeded() {
        // Ensure storage directory exists without fabricating sample user entries.
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Saved LTD Voice / Text Suggestions

    func loadRecentSuggestions() -> [String] {
        queue.sync {
            guard let data = try? Data(contentsOf: recentSuggestionsURL),
                  let items = try? decoder.decode([String].self, from: data) else {
                return []
            }
            return items
        }
    }

    func addRecentSuggestion(_ rawText: String) {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var items = loadRecentSuggestions()
        items.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        items.insert(trimmed, at: 0)
        if items.count > 12 {
            items = Array(items.prefix(12))
        }
        queue.sync {
            if let data = try? encoder.encode(items) {
                try? data.write(to: recentSuggestionsURL, options: [.atomic])
            }
        }
    }

    func removeRecentSuggestion(_ text: String) {
        var items = loadRecentSuggestions()
        items.removeAll { $0.caseInsensitiveCompare(text) == .orderedSame }
        queue.sync {
            if let data = try? encoder.encode(items) {
                try? data.write(to: recentSuggestionsURL, options: [.atomic])
            }
        }
    }

    // MARK: - Action Plans ("Kế hoạch" Action Track)

    func loadPlans() -> [ActionPlan] {
        queue.sync {
            guard let data = try? Data(contentsOf: plansURL),
                  let plans = try? decoder.decode([ActionPlan].self, from: data) else {
                return []
            }
            return plans
        }
    }

    func savePlans(_ plans: [ActionPlan], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(plans) {
                try? data.write(to: plansURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    func priorityPlan() -> ActionPlan? {
        let plans = loadPlans()
        return plans.first(where: { $0.isPriority && !$0.isFullyCompleted })
            ?? plans.first(where: { !$0.isFullyCompleted })
            ?? plans.first
    }

    func savePlanAnchorImage(_ data: Data, for planID: UUID) -> String? {
        let filename = "plan_anchor_\(planID.uuidString).jpg"
        let url = baseDirectory.appendingPathComponent(filename)
        queue.sync {
            try? data.write(to: url, options: [.atomic])
        }
        return filename
    }

    func loadPlanAnchorImageData(filename: String) -> Data? {
        let url = baseDirectory.appendingPathComponent(filename)
        return queue.sync {
            try? Data(contentsOf: url)
        }
    }

    @discardableResult
    func togglePlanStepCompletion(planID: UUID, stepID: UUID, reloadWidgets shouldReload: Bool = true) -> (updatedPlan: ActionPlan?, unlockedStageTitle: String?, blockedByTitle: String?) {
        var plans = loadPlans()
        guard let pIdx = plans.firstIndex(where: { $0.id == planID }) else {
            return (nil, nil, nil)
        }

        let prevActiveStageIdx = plans[pIdx].activeStageIndex

        for sIdx in plans[pIdx].stages.indices {
            if let stIdx = plans[pIdx].stages[sIdx].steps.firstIndex(where: { $0.id == stepID }) {
                let step = plans[pIdx].stages[sIdx].steps[stIdx]
                if !step.isCompleted, let blocker = plans[pIdx].blockerStepTitle(for: step) {
                    return (nil, nil, blocker)
                }

                plans[pIdx].stages[sIdx].steps[stIdx].isCompleted.toggle()
                let nowDone = plans[pIdx].stages[sIdx].steps[stIdx].isCompleted
                plans[pIdx].stages[sIdx].steps[stIdx].completedAt = nowDone ? Date() : nil

                let updatedPlan = plans[pIdx]
                savePlans(plans, reloadWidgets: shouldReload)

                // Sync any auto-fed ReminderTask linked to this plan step
                var tasks = loadTasks()
                if let tIdx = tasks.firstIndex(where: { $0.linkedPlanStepID == stepID }) {
                    tasks[tIdx].isCompleted = nowDone
                    tasks[tIdx].completedAt = nowDone ? Date() : nil
                    tasks[tIdx].updatedAt = Date()
                    saveTasks(tasks, reloadWidgets: shouldReload)
                }

                if nowDone {
                    recordProductivityEvent(isSnooze: false, isHighPriority: true)
                }

                var unlockedTitle: String? = nil
                let newActiveStageIdx = updatedPlan.activeStageIndex
                if nowDone && newActiveStageIdx > prevActiveStageIdx && updatedPlan.stages.indices.contains(newActiveStageIdx) {
                    unlockedTitle = updatedPlan.stages[newActiveStageIdx].title
                }
                return (updatedPlan, unlockedTitle, nil)
            }
        }
        return (nil, nil, nil)
    }

    /// Auto-Feed: automatically pulls 1–2 smallest unblocked steps from active Auto-Feed plans into the Today task list.
    @discardableResult
    func autoFeedPlanStepsIntoToday(now: Date = Date(), reloadWidgets shouldReload: Bool = true) -> Int {
        let plans = loadPlans()
        var tasks = loadTasks()
        let prefs = loadPreferences()
        let cal = Calendar.current
        let todayEvening = cal.date(bySettingHour: 18, minute: 0, second: 0, of: now) ?? now.addingTimeInterval(3600)
        var addedCount = 0

        for plan in plans where plan.autoFeedEnabled && !plan.isFullyCompleted {
            let steps = plan.nextActionableSteps(limit: 2)
            for step in steps {
                // Skip if already present (completed or active)
                if tasks.contains(where: { $0.linkedPlanStepID == step.id }) {
                    continue
                }
                let dueDate: Date
                if cal.isDateInToday(step.scheduledDate) && step.scheduledDate > now {
                    dueDate = step.scheduledDate
                } else {
                    dueDate = todayEvening > now ? todayEvening : now.addingTimeInterval(3600)
                }
                let energy: EnergyLevel = step.estimatedMinutes <= 10 ? .quick : (step.estimatedMinutes <= 25 ? .medium : .deep)
                let task = ReminderTask(
                    title: "\(plan.emoji) \(step.title)",
                    notes: "Tự động bơm từ kế hoạch: \(plan.title)",
                    dueDate: dueDate,
                    priority: plan.isPriority ? .high : .medium,
                    advanceAlerts: prefs.defaultAdvanceAlerts,
                    alarmSound: prefs.defaultSound,
                    isTimeSensitive: plan.isPriority,
                    snoozeMinutes: prefs.defaultSnoozeMinutes,
                    tags: ["Kế hoạch", plan.title],
                    energyLevel: energy,
                    estimatedMinutes: step.estimatedMinutes,
                    contextCategory: .personal,
                    linkedPlanID: plan.id,
                    linkedPlanStepID: step.id
                )
                tasks.insert(task, at: 0)
                addedCount += 1
            }
        }

        if addedCount > 0 {
            saveTasks(tasks, reloadWidgets: shouldReload)
        }
        return addedCount
    }

    // MARK: - Tasks

    func loadTasks() -> [ReminderTask] {
        queue.sync {
            guard let data = try? Data(contentsOf: tasksURL),
                  let tasks = try? decoder.decode([ReminderTask].self, from: data) else {
                return []
            }
            return tasks
        }
    }

    func saveTasks(_ tasks: [ReminderTask], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(tasks) {
                try? data.write(to: tasksURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    @discardableResult
    func toggleTaskCompletion(id: UUID) -> (updatedTask: ReminderTask?, spawnedNext: ReminderTask?) {
        var tasks = loadTasks()
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return (nil, nil) }

        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        tasks[idx].updatedAt = Date()
        let updated = tasks[idx]

        // Bidirectional sync with linked ActionPlan step
        if let planID = updated.linkedPlanID, let stepID = updated.linkedPlanStepID {
            var plans = loadPlans()
            if let pIdx = plans.firstIndex(where: { $0.id == planID }) {
                for sIdx in plans[pIdx].stages.indices {
                    if let stIdx = plans[pIdx].stages[sIdx].steps.firstIndex(where: { $0.id == stepID }) {
                        plans[pIdx].stages[sIdx].steps[stIdx].isCompleted = updated.isCompleted
                        plans[pIdx].stages[sIdx].steps[stIdx].completedAt = updated.completedAt
                        savePlans(plans, reloadWidgets: false)
                        break
                    }
                }
            }
        }

        var spawnedNext: ReminderTask?
        if updated.isCompleted {
            recordProductivityEvent(isSnooze: false, isHighPriority: updated.priority.sortWeight >= 2)
            if let nextDue = updated.repeatRule.nextDate(after: updated.dueDate) {
                let nextTask = ReminderTask(
                    title: updated.title,
                    notes: updated.notes,
                    dueDate: nextDue,
                    isCompleted: false,
                    priority: updated.priority,
                    repeatRule: updated.repeatRule,
                    advanceAlerts: updated.advanceAlerts,
                    alarmSound: updated.alarmSound,
                    isTimeSensitive: updated.isTimeSensitive,
                    snoozeMinutes: updated.snoozeMinutes,
                    tags: updated.tags,
                    energyLevel: updated.energyLevel,
                    estimatedMinutes: updated.estimatedMinutes,
                    contextCategory: updated.contextCategory,
                    contextTrigger: updated.contextTrigger
                )
                tasks.append(nextTask)
                spawnedNext = nextTask
            }
        }

        saveTasks(tasks)
        return (updated, spawnedNext)
    }

    @discardableResult
    func snoozeTask(id: UUID, minutes: Int) -> ReminderTask? {
        let targetDate = max(Date(), Date()).addingTimeInterval(TimeInterval(minutes * 60))
        return snoozeTask(id: id, toDate: targetDate, customBase: true, minutes: minutes)
    }

    @discardableResult
    func snoozeTask(id: UUID, toDate: Date, customBase: Bool = false, minutes: Int = 0) -> ReminderTask? {
        var tasks = loadTasks()
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return nil }
        if customBase {
            let baseDate = max(Date(), tasks[idx].dueDate)
            tasks[idx].dueDate = baseDate.addingTimeInterval(TimeInterval(minutes * 60))
        } else {
            tasks[idx].dueDate = toDate
        }
        tasks[idx].isCompleted = false
        tasks[idx].snoozeCount += 1
        tasks[idx].updatedAt = Date()
        let updated = tasks[idx]
        recordProductivityEvent(isSnooze: true, isHighPriority: updated.priority.sortWeight >= 2)
        saveTasks(tasks)
        return updated
    }

    // MARK: - Sticky Notes

    func loadNotes() -> [StickyNote] {
        queue.sync {
            guard let data = try? Data(contentsOf: notesURL),
                  let notes = try? decoder.decode([StickyNote].self, from: data) else {
                return []
            }
            return notes
        }
    }

    func saveNotes(_ notes: [StickyNote], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(notes) {
                try? data.write(to: notesURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    func pinnedNotes() -> [StickyNote] {
        loadNotes()
            .filter(\.isPinnedToWidget)
            .sorted {
                if $0.pinOrder != $1.pinOrder { return $0.pinOrder < $1.pinOrder }
                return $0.updatedAt > $1.updatedAt
            }
    }

    var selectedWidgetNoteIndex: Int {
        get { defaults.integer(forKey: selectedNoteIndexKey) }
        set {
            defaults.set(newValue, forKey: selectedNoteIndexKey)
            reloadWidgets()
        }
    }

    func cycleWidgetPinnedNote(delta: Int) {
        let pinned = pinnedNotes()
        guard !pinned.isEmpty else {
            selectedWidgetNoteIndex = 0
            return
        }
        let current = selectedWidgetNoteIndex
        let next = (current + delta + pinned.count) % pinned.count
        selectedWidgetNoteIndex = next
    }

    // MARK: - Shared Lists

    func loadSharedLists() -> [SharedList] {
        queue.sync {
            guard let data = try? Data(contentsOf: sharedListsURL),
                  let lists = try? decoder.decode([SharedList].self, from: data) else {
                return []
            }
            return lists
        }
    }

    func saveSharedLists(_ lists: [SharedList], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(lists) {
                try? data.write(to: sharedListsURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    func toggleSharedListItem(listID: UUID, itemID: UUID) {
        var lists = loadSharedLists()
        guard let lIdx = lists.firstIndex(where: { $0.id == listID }),
              let iIdx = lists[lIdx].items.firstIndex(where: { $0.id == itemID }) else { return }
        lists[lIdx].items[iIdx].isChecked.toggle()
        lists[lIdx].items[iIdx].updatedAt = Date()
        lists[lIdx].updatedAt = Date()
        saveSharedLists(lists)
    }

    // MARK: - Productivity & Gentle Streak

    func loadProductivity() -> ProductivityData {
        queue.sync {
            guard let data = try? Data(contentsOf: productivityURL),
                  let prod = try? decoder.decode(ProductivityData.self, from: data) else {
                return ProductivityData()
            }
            return prod
        }
    }

    func saveProductivity(_ dataModel: ProductivityData) {
        queue.sync {
            if let data = try? encoder.encode(dataModel) {
                try? data.write(to: productivityURL, options: [.atomic])
            }
        }
    }

    func recordProductivityEvent(isSnooze: Bool, isHighPriority: Bool, at date: Date = Date()) {
        var prod = loadProductivity()
        prod.logs.append(ProductivityLogEntry(timestamp: date, isSnooze: isSnooze, isHighPriority: isHighPriority))
        if prod.logs.count > 400 {
            prod.logs = Array(prod.logs.suffix(400))
        }

        if !isSnooze {
            let todayKey = Self.dayKey(for: date)
            let completedToday = prod.logs.filter { !$0.isSnooze && Self.dayKey(for: $0.timestamp) == todayKey }.count
            if completedToday >= prod.streak.dailyTopGoal && prod.streak.lastQualifiedDayKey != todayKey {
                if let prevKey = prod.streak.lastQualifiedDayKey,
                   let prevDate = Self.date(fromDayKey: prevKey) {
                    let gap = Calendar.current.dateComponents([.day], from: prevDate, to: Calendar.current.startOfDay(for: date)).day ?? 1
                    if gap == 1 {
                        prod.streak.currentStreak += 1
                    } else if gap == 2 && prod.streak.freezeDaysAvailable > 0 {
                        // Gentle Freeze Day protects the streak!
                        prod.streak.freezeDaysAvailable -= 1
                        prod.streak.usedFreezeDayKeys.append(prevKey)
                        prod.streak.currentStreak += 1
                    } else if gap > 1 {
                        prod.streak.currentStreak = 1
                    }
                } else {
                    prod.streak.currentStreak = max(1, prod.streak.currentStreak + 1)
                }
                prod.streak.longestStreak = max(prod.streak.longestStreak, prod.streak.currentStreak)
                prod.streak.lastQualifiedDayKey = todayKey
                if prod.streak.currentStreak % 7 == 0 && prod.streak.freezeDaysAvailable < 3 {
                    prod.streak.freezeDaysAvailable += 1
                }
            }
        }
        saveProductivity(prod)
    }

    static func dayKey(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    static func date(fromDayKey key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    // MARK: - Custom Background Photo

    func saveCustomBackgroundPhoto(_ jpegData: Data) {
        queue.sync {
            try? jpegData.write(to: customBackgroundPhotoURL, options: [.atomic])
        }
        reloadWidgets()
    }

    func loadCustomBackgroundPhotoData() -> Data? {
        queue.sync {
            try? Data(contentsOf: customBackgroundPhotoURL)
        }
    }

    func removeCustomBackgroundPhoto() {
        queue.sync {
            try? FileManager.default.removeItem(at: customBackgroundPhotoURL)
        }
        reloadWidgets()
    }

    // MARK: - Preferences

    func loadPreferences() -> AppPreferences {
        queue.sync {
            guard let data = try? Data(contentsOf: prefsURL),
                  let prefs = try? decoder.decode(AppPreferences.self, from: data) else {
                return AppPreferences()
            }
            return prefs
        }
    }

    func savePreferences(_ prefs: AppPreferences) {
        queue.sync {
            if let data = try? encoder.encode(prefs) {
                try? data.write(to: prefsURL, options: [.atomic])
            }
        }
        reloadWidgets()
    }

    func setPendingVoiceCapture(_ value: Bool) {
        defaults.set(value, forKey: "pending_open_voice_capture")
    }

    func consumePendingVoiceCapture() -> Bool {
        guard defaults.bool(forKey: "pending_open_voice_capture") else { return false }
        defaults.set(false, forKey: "pending_open_voice_capture")
        return true
    }

    // MARK: - Widget Sync

    func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - Rich Vietnamese Sample Data

    static func sampleTasks(now: Date = Date()) -> [ReminderTask] {
        let cal = Calendar.current
        let in45Min = now.addingTimeInterval(45 * 60)
        let in3Hours = now.addingTimeInterval(3 * 3600)
        let tomorrowMorning = cal.date(bySettingHour: 9, minute: 0, second: 0, of: cal.date(byAdding: .day, value: 1, to: now) ?? now) ?? now.addingTimeInterval(86400)
        let in14Days = cal.date(bySettingHour: 17, minute: 0, second: 0, of: cal.date(byAdding: .day, value: 14, to: now) ?? now) ?? now.addingTimeInterval(14 * 86400)

        return [
            ReminderTask(
                title: "Làm bài trình chiếu báo cáo tuần",
                notes: "Đính kèm bảng số liệu kết quả và tài liệu tóm tắt tiến độ.",
                dueDate: in45Min,
                priority: .urgent,
                repeatRule: .weekly,
                advanceAlerts: [.fifteenMinutes, .oneHour],
                alarmSound: .urgentPulse,
                isTimeSensitive: true,
                snoozeMinutes: 5,
                tags: ["Công việc", "Gấp"],
                energyLevel: .deep,
                estimatedMinutes: 30,
                contextCategory: .work,
                accountabilityBuddyName: "Minh Anh"
            ),
            ReminderTask(
                title: "Thanh toán hóa đơn điện & mạng",
                notes: "Kiểm tra ứng dụng ngân hàng trước 18:00 để tránh trễ hạn.",
                dueDate: in3Hours,
                priority: .high,
                repeatRule: .monthly,
                advanceAlerts: [.oneHour, .oneDay],
                alarmSound: .crystalBell,
                isTimeSensitive: true,
                snoozeMinutes: 15,
                tags: ["Cá nhân", "Hóa đơn"],
                energyLevel: .quick,
                estimatedMinutes: 5,
                contextCategory: .personal
            ),
            ReminderTask(
                title: "Nghe bài nói tiếng Anh 15 phút",
                notes: "Tự động nhắc khi kết nối tai nghe AirPods.",
                dueDate: tomorrowMorning,
                priority: .medium,
                repeatRule: .daily,
                advanceAlerts: [.fifteenMinutes],
                alarmSound: .morningMarimba,
                tags: ["Học tập"],
                energyLevel: .quick,
                estimatedMinutes: 15,
                contextCategory: .personal,
                contextTrigger: .airpodsConnected
            ),
            ReminderTask(
                title: "Tưới cây ban công & uống vitamin",
                notes: "Nhắc nhẹ mỗi khi về đến nhà.",
                dueDate: tomorrowMorning,
                priority: .low,
                repeatRule: .daily,
                advanceAlerts: [],
                alarmSound: .gentleChime,
                tags: ["Gia đình"],
                energyLevel: .quick,
                estimatedMinutes: 5,
                contextCategory: .personal,
                contextTrigger: .arrivingHome
            ),
            ReminderTask(
                title: "Hoàn thành mục tiêu Tết 2027",
                notes: "Cột mốc lớn: chốt công việc năm cũ, mua quà biếu gia đình và đặt vé.",
                dueDate: in14Days,
                priority: .high,
                alarmSound: .crystalBell,
                tags: ["Cột mốc"],
                energyLevel: .deep,
                estimatedMinutes: 60,
                contextCategory: .personal,
                substeps: [
                    TaskSubstep(title: "Lên danh sách quà biếu hai bên gia đình", estimatedMinutes: 10, isDone: true),
                    TaskSubstep(title: "Kiểm tra lịch nghỉ và phương tiện di chuyển", estimatedMinutes: 10, isDone: true),
                    TaskSubstep(title: "Tổng kết công việc bàn giao trước nghỉ lễ", estimatedMinutes: 20, isDone: false),
                    TaskSubstep(title: "Dọn dẹp nhà cửa và trang trí góc làm việc", estimatedMinutes: 20, isDone: false)
                ],
                isMilestone: true
            ),
            ReminderTask(
                title: "Học khóa nhiếp ảnh cơ bản cuối tuần",
                notes: "Chưa gấp — để trong hộp ủ ý tưởng, Chủ Nhật xem lại.",
                dueDate: in14Days,
                priority: .low,
                tags: ["Ý tưởng"],
                energyLevel: .medium,
                estimatedMinutes: 30,
                contextCategory: .personal,
                isSomeday: true
            )
        ]
    }

    static func sampleNotes(now: Date = Date()) -> [StickyNote] {
        [
            StickyNote(
                title: "Việc cần nhớ hôm nay",
                content: "• Gọi anh Minh chốt lịch thứ 5\n• Mua cà phê hạt & sữa tươi\n• Gửi bản hợp đồng đã ký",
                color: .sunshine,
                isPinnedToWidget: true,
                pinOrder: 0,
                createdAt: now.addingTimeInterval(-3600),
                updatedAt: now.addingTimeInterval(-1200)
            ),
            StickyNote(
                title: "Ý tưởng nhanh",
                content: "Mở ứng dụng là viết ghi chú được ngay và hẹn giờ báo chuông chỉ trong một chạm.",
                color: .mint,
                isPinnedToWidget: true,
                pinOrder: 1,
                createdAt: now.addingTimeInterval(-7200),
                updatedAt: now.addingTimeInterval(-3000)
            ),
            StickyNote(
                title: "Danh sách đi siêu thị",
                content: "• Trứng gà ta\n• Rau cải xanh, cà chua\n• Ức gà & yến mạch",
                color: .peach,
                isPinnedToWidget: true,
                pinOrder: 2,
                createdAt: now.addingTimeInterval(-10800),
                updatedAt: now.addingTimeInterval(-5400)
            )
        ]
    }

    static func sampleSharedLists() -> [SharedList] {
        [
            SharedList(
                title: "Đi siêu thị cuối tuần",
                emoji: "🛒",
                members: ["Lê Tiến Dũng", "Gia đình"],
                items: [
                    SharedListItem(title: "Trứng gà ta (1 vỉ)", isChecked: true, assignee: "Dũng"),
                    SharedListItem(title: "Sữa tươi không đường", isChecked: false, assignee: "Dũng"),
                    SharedListItem(title: "Rau cải ngọt & cà chua", isChecked: false, assignee: "Vợ"),
                    SharedListItem(title: "Trái cây tráng miệng", isChecked: false, assignee: "Vợ")
                ]
            ),
            SharedList(
                title: "Đồ mang đi du lịch",
                emoji: "🧳",
                members: ["Lê Tiến Dũng", "Nhóm bạn"],
                items: [
                    SharedListItem(title: "Sạc dự phòng & dây sạc", isChecked: true, assignee: "Dũng"),
                    SharedListItem(title: "Áo khoác gió & kính râm", isChecked: false, assignee: "Dũng"),
                    SharedListItem(title: "Thuốc say xe & băng cá nhân", isChecked: false, assignee: "Bạn")
                ]
            )
        ]
    }
}
