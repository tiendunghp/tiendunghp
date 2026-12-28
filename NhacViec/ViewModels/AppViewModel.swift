import Foundation
import SwiftUI
import UIKit

enum TaskFilter: String, CaseIterable, Identifiable {
    case active = "Cần làm"
    case today = "Hôm nay"
    case overdue = "Quá hạn"
    case upcoming = "Sắp tới"
    case someday = "Ủ ý tưởng"
    case completed = "Đã xong"

    var id: String { rawValue }
}

enum QuickDeadlinePreset: String, CaseIterable, Identifiable {
    case in15Min = "+15 phút"
    case in1Hour = "+1 giờ"
    case tonight = "Tối nay 20:00"
    case tomorrowMorning = "Ngày mai 09:00"

    var id: String { rawValue }

    func targetDate(from now: Date = Date()) -> Date {
        let cal = Calendar.current
        switch self {
        case .in15Min:
            return now.addingTimeInterval(15 * 60)
        case .in1Hour:
            return now.addingTimeInterval(60 * 60)
        case .tonight:
            if let candidate = cal.date(bySettingHour: 20, minute: 0, second: 0, of: now), candidate > now {
                return candidate
            }
            return now.addingTimeInterval(2 * 3600)
        case .tomorrowMorning:
            let tomorrow = cal.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86400)
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        }
    }
}

enum SmartSnoozeOption: String, CaseIterable, Identifiable {
    case fifteenMinutes = "15 phút nữa"
    case tonight = "Tối nay (20:00)"
    case thisWeekend = "Cuối tuần này"
    case arrivingHome = "Khi tôi về đến nhà"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .fifteenMinutes: return "clock.arrow.circlepath"
        case .tonight: return "moon.stars.fill"
        case .thisWeekend: return "sun.max.fill"
        case .arrivingHome: return "house.fill"
        }
    }
}

struct PlanFocusCheckIn: Identifiable, Equatable {
    let id = UUID()
    let planID: UUID
    let stepID: UUID
    let stepTitle: String
}

enum HomeSection: String, CaseIterable, Identifiable {
    case overview = "Tổng quan"
    case calendarTasks = "Công việc"
    case notes = "Ghi chú"

    var id: String { rawValue }
}

@MainActor
final class AppViewModel: ObservableObject {
    @Published var tasks: [ReminderTask] = []
    @Published var notes: [StickyNote] = []
    @Published var plans: [ActionPlan] = []
    @Published var sharedLists: [SharedList] = []
    @Published var recentSuggestions: [String] = []
    @Published var productivity: ProductivityData = ProductivityData()
    @Published var preferences: AppPreferences = AppPreferences()
    @Published var customBackgroundImage: UIImage? = nil

    /// 0 = Nhắc việc LTD, 1 = Kế hoạch, 2 = Cài đặt
    @Published var selectedTab: Int = 0
    @Published var selectedHomeSection: HomeSection = .overview
    @Published var taskFilter: TaskFilter = .active
    @Published var searchQuery: String = ""
    @Published var isTiredMode: Bool = false
    @Published var selectedEnergyFilter: EnergyLevel? = nil

    // Modals & sheets
    @Published var isShowingQuickNoteSheet: Bool = false
    @Published var isShowingQuickCaptureSheet: Bool = false
    @Published var quickCaptureInitialMode: CaptureMode = .nlpVoice
    @Published var autoStartVoiceCapture: Bool = false
    @Published var isShowingThemeStudio: Bool = false
    @Published var editingTask: ReminderTask?
    @Published var isCreatingNewTask: Bool = false
    @Published var prefilledTaskDueDate: Date? = nil
    @Published var editingNote: StickyNote?

    // Anti-procrastination "Làm thử 2 phút" suggestion after >2 snoozes
    @Published var microStartSuggestionTask: ReminderTask? = nil

    // Plan Focus Session completion check-in ("Bạn đã xong bước này chưa?")
    @Published var pendingFocusCheckIn: PlanFocusCheckIn? = nil

    // Toast feedback banner
    @Published var toastMessage: String?

    private let store: AppGroupStore

    init(store: AppGroupStore = .shared) {
        self.store = store
        store.seedIfNeeded()
        _ = store.autoFeedPlanStepsIntoToday(reloadWidgets: false)
        reloadFromStore()
        NotificationManager.shared.configureCategories()
        NotificationManager.shared.refreshAuthorizationStatus()
        CalendarGapService.shared.scanTodayGaps()
        if let home = preferences.homeLocation {
            ContextTriggerService.shared.startMonitoringHome(home)
        }
    }

    func reloadFromStore() {
        tasks = store.loadTasks()
        notes = store.loadNotes()
        plans = store.loadPlans()
        sharedLists = store.loadSharedLists()
        recentSuggestions = store.loadRecentSuggestions()
        productivity = store.loadProductivity()
        preferences = store.loadPreferences()
        if let photoData = store.loadCustomBackgroundPhotoData() {
            customBackgroundImage = UIImage(data: photoData)
        } else {
            customBackgroundImage = nil
        }
        LiveActivityManager.shared.refreshActiveState()
        if !LiveActivityManager.shared.isPlanFocusSession,
           let activeID = LiveActivityManager.shared.activeTaskID {
            LiveActivityManager.shared.activeTask = tasks.first(where: { $0.id == activeID && !$0.isCompleted })
        }
    }

    // MARK: - Focus-Filtered Computed Views

    private func matchesActiveFocus(_ task: ReminderTask) -> Bool {
        guard let focusCat = preferences.activeFocusCategory else { return true }
        return task.contextCategory == focusCat
    }

    var activeTasks: [ReminderTask] {
        tasks
            .filter { !$0.isCompleted && !$0.isSomeday && matchesActiveFocus($0) }
            .filter { task in
                if isTiredMode { return task.energyLevel == .quick }
                if let ef = selectedEnergyFilter { return task.energyLevel == ef }
                return true
            }
            .sorted {
                if $0.isOverdue != $1.isOverdue { return $0.isOverdue }
                if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
                return $0.priority.sortWeight > $1.priority.sortWeight
            }
    }

    var nextUrgentDeadline: ReminderTask? {
        activeTasks.first
    }

    var todayTasks: [ReminderTask] {
        activeTasks.filter { $0.isDueToday || $0.isOverdue }
    }

    var somedayTasks: [ReminderTask] {
        tasks
            .filter { !$0.isCompleted && $0.isSomeday }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    var milestoneTasks: [ReminderTask] {
        tasks
            .filter { !$0.isCompleted && $0.isMilestone }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var pinnedNotes: [StickyNote] {
        notes
            .filter(\.isPinnedToWidget)
            .sorted {
                if $0.pinOrder != $1.pinOrder { return $0.pinOrder < $1.pinOrder }
                return $0.updatedAt > $1.updatedAt
            }
    }

    var filteredTasks: [ReminderTask] {
        let base: [ReminderTask]
        switch taskFilter {
        case .active:
            base = tasks.filter { !$0.isCompleted && !$0.isSomeday && matchesActiveFocus($0) }
        case .today:
            base = tasks.filter { !$0.isCompleted && !$0.isSomeday && ($0.isDueToday || $0.isOverdue) && matchesActiveFocus($0) }
        case .overdue:
            base = tasks.filter { $0.isOverdue && matchesActiveFocus($0) }
        case .upcoming:
            base = tasks.filter { !$0.isCompleted && !$0.isSomeday && !$0.isDueToday && !$0.isOverdue && matchesActiveFocus($0) }
        case .someday:
            base = tasks.filter { !$0.isCompleted && $0.isSomeday }
        case .completed:
            base = tasks.filter { $0.isCompleted }
        }

        let energyFiltered = base.filter { task in
            if isTiredMode && taskFilter != .completed { return task.energyLevel == .quick }
            if let ef = selectedEnergyFilter, taskFilter != .completed { return task.energyLevel == ef }
            return true
        }

        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let searched = query.isEmpty ? energyFiltered : energyFiltered.filter {
            $0.title.lowercased().contains(query) ||
            $0.notes.lowercased().contains(query) ||
            $0.tags.contains(where: { $0.lowercased().contains(query) })
        }

        return searched.sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            if lhs.dueDate != rhs.dueDate { return lhs.dueDate < rhs.dueDate }
            return lhs.priority.sortWeight > rhs.priority.sortWeight
        }
    }

    var completedTodayCount: Int {
        tasks.filter { task in
            guard let completedAt = task.completedAt else { return false }
            return Calendar.current.isDateInToday(completedAt)
        }.count
    }

    var totalTodayCount: Int {
        todayTasks.count + completedTodayCount
    }

    // MARK: - Quick Modal Launchers & Appearance

    func openNewTaskSheet(prefilledDate: Date? = nil) {
        prefilledTaskDueDate = prefilledDate
        isCreatingNewTask = true
    }

    func openInstantVoiceReminder() {
        FeedbackService.shared.gentleTap()
        quickCaptureInitialMode = .nlpVoice
        autoStartVoiceCapture = true
        isShowingQuickCaptureSheet = true
    }

    func cycleAppearanceMode() {
        let next: AppAppearanceMode
        switch preferences.theme.appearanceMode {
        case .system: next = .dark
        case .dark: next = .light
        case .light: next = .system
        }
        updatePreferences { $0.theme.appearanceMode = next }
        FeedbackService.shared.gentleTap()
        showToast("Đã chuyển giao diện: \(next.title)")
    }

    // MARK: - Task Mutations

    func upsertTask(_ task: ReminderTask) {
        var mutable = task
        mutable.updatedAt = Date()
        if let idx = tasks.firstIndex(where: { $0.id == mutable.id }) {
            tasks[idx] = mutable
        } else {
            tasks.insert(mutable, at: 0)
        }
        store.saveTasks(tasks)
        if mutable.isSomeday || mutable.isCompleted {
            NotificationManager.shared.cancelNotifications(for: mutable.id)
        } else {
            NotificationManager.shared.scheduleNotifications(for: mutable)
        }
        FeedbackService.shared.gentleTap()
        syncLiveActivityIfNeeded()
        showToast(mutable.isSomeday ? "Đã cất vào Hộp Chờ & Ủ ý tưởng" : "Đã lưu nhắc việc và đặt chuông báo")
    }

    var completedTasksCount: Int {
        tasks.filter(\.isCompleted).count
    }

    func removeRecentSuggestion(_ text: String) {
        store.removeRecentSuggestion(text)
        recentSuggestions = store.loadRecentSuggestions()
    }

    func clearCompletedTasks() {
        let completed = tasks.filter(\.isCompleted)
        guard !completed.isEmpty else { return }
        for task in completed {
            NotificationManager.shared.cancelNotifications(for: task.id)
        }
        tasks.removeAll(where: { $0.isCompleted })
        store.saveTasks(tasks)
        FeedbackService.shared.gentleTap()
        syncLiveActivityIfNeeded()
        showToast("Đã loại bỏ \(completed.count) công việc đã hoàn thành")
    }

    func createTaskFromNLP(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.addRecentSuggestion(trimmed)
        recentSuggestions = store.loadRecentSuggestions()
        let parsed = VietnameseNLPParser.parse(trimmed)
        let newTask = ReminderTask(
            title: parsed.title,
            notes: parsed.attachedURL ?? "",
            dueDate: parsed.dueDate,
            priority: parsed.priority,
            repeatRule: parsed.repeatRule,
            advanceAlerts: preferences.defaultAdvanceAlerts,
            alarmSound: preferences.defaultSound,
            isTimeSensitive: parsed.priority == .urgent || preferences.defaultTimeSensitive,
            snoozeMinutes: preferences.defaultSnoozeMinutes,
            tags: [parsed.contextCategory.title],
            energyLevel: parsed.energyLevel,
            estimatedMinutes: parsed.estimatedMinutes,
            contextCategory: parsed.contextCategory,
            contextTrigger: parsed.contextTrigger,
            attachedURL: parsed.attachedURL
        )
        upsertTask(newTask)
    }

    func toggleTask(_ task: ReminderTask) {
        let result = store.toggleTaskCompletion(id: task.id)
        reloadFromStore()

        if let updated = result.updatedTask {
            if updated.isCompleted {
                FeedbackService.shared.taskCompleted()
                NotificationManager.shared.cancelNotifications(for: updated.id)
                if result.spawnedNext != nil {
                    showToast("Đã xong! Đã tự tạo lịch lặp tiếp theo")
                } else {
                    showToast("Đã hoàn thành: \(updated.title)")
                }
            } else {
                FeedbackService.shared.gentleTap()
                NotificationManager.shared.scheduleNotifications(for: updated)
            }
        }
        if let next = result.spawnedNext {
            NotificationManager.shared.scheduleNotifications(for: next)
        }
        syncLiveActivityIfNeeded()
    }

    func snoozeTask(_ task: ReminderTask, minutes: Int) {
        if let updated = store.snoozeTask(id: task.id, minutes: minutes) {
            reloadFromStore()
            NotificationManager.shared.scheduleNotifications(for: updated)
            FeedbackService.shared.warningTap()
            syncLiveActivityIfNeeded()
            if updated.snoozeCount > 2 {
                microStartSuggestionTask = updated
            } else {
                showToast("Đã báo lại sau \(minutes) phút")
            }
        }
    }

    func smartSnooze(_ task: ReminderTask, option: SmartSnoozeOption) {
        let cal = Calendar.current
        let now = Date()

        switch option {
        case .fifteenMinutes:
            snoozeTask(task, minutes: 15)
        case .tonight:
            let tonight = cal.date(bySettingHour: 20, minute: 0, second: 0, of: now) ?? now.addingTimeInterval(3 * 3600)
            let target = tonight > now ? tonight : (cal.date(byAdding: .day, value: 1, to: tonight) ?? tonight)
            if let updated = store.snoozeTask(id: task.id, toDate: target) {
                reloadFromStore()
                NotificationManager.shared.scheduleNotifications(for: updated)
                if updated.snoozeCount > 2 { microStartSuggestionTask = updated }
                else { showToast("Đã dời sang Tối nay (20:00)") }
            }
        case .thisWeekend:
            let comps = DateComponents(hour: 9, minute: 0, weekday: 7) // Thứ 7 09:00
            let sat = cal.nextDate(after: now, matching: comps, matchingPolicy: .nextTime) ?? now.addingTimeInterval(2 * 86400)
            if let updated = store.snoozeTask(id: task.id, toDate: sat) {
                reloadFromStore()
                NotificationManager.shared.scheduleNotifications(for: updated)
                if updated.snoozeCount > 2 { microStartSuggestionTask = updated }
                else { showToast("Đã dời sang Cuối tuần này (Thứ 7, 09:00)") }
            }
        case .arrivingHome:
            guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
            tasks[idx].contextTrigger = .arrivingHome
            tasks[idx].snoozeCount += 1
            tasks[idx].updatedAt = now
            let updated = tasks[idx]
            store.saveTasks(tasks)
            reloadFromStore()
            if updated.snoozeCount > 2 {
                microStartSuggestionTask = updated
            } else {
                showToast("Sẽ tự nhắc ngay khi bạn về đến nhà")
            }
        }
    }

    func deleteTask(_ task: ReminderTask) {
        NotificationManager.shared.cancelNotifications(for: task.id)
        tasks.removeAll { $0.id == task.id }
        store.saveTasks(tasks)
        syncLiveActivityIfNeeded()
    }

    // MARK: - Anti-Procrastination: Magic Breakdown, Micro-Start 2m, Someday Box

    func magicBreakdown(for task: ReminderTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let steps = SmartTaskBreakdownEngine.generateSteps(for: task)
        tasks[idx].substeps = steps
        tasks[idx].updatedAt = Date()
        store.saveTasks(tasks)
        FeedbackService.shared.gentleTap()
        showToast("Đã chia nhỏ thành \(steps.count) bước dễ làm (5–10 phút/bước)")
    }

    func toggleSubstep(taskID: UUID, substepID: UUID) {
        guard let tIdx = tasks.firstIndex(where: { $0.id == taskID }),
              let sIdx = tasks[tIdx].substeps.firstIndex(where: { $0.id == substepID }) else { return }
        tasks[tIdx].substeps[sIdx].isDone.toggle()
        tasks[tIdx].updatedAt = Date()
        store.saveTasks(tasks)
        FeedbackService.shared.substepToggled()
    }

    func startTwoMinuteMicroStart(for task: ReminderTask) {
        microStartSuggestionTask = nil
        FeedbackService.shared.gentleTap()
        Task {
            let outcome = await LiveActivityManager.shared.startTwoMinuteMicroStart(
                for: task,
                completedToday: completedTodayCount,
                totalToday: totalTodayCount
            )
            switch outcome {
            case .startedNative:
                showToast("Bắt đầu làm thử 2 phút (120s) trên Đảo trực tiếp!")
            case .startedInAppFallback(let reason):
                showToast(reason)
            case .stopped:
                break
            }
        }
    }

    func moveToSomeday(_ task: ReminderTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isSomeday = true
        tasks[idx].updatedAt = Date()
        NotificationManager.shared.cancelNotifications(for: task.id)
        store.saveTasks(tasks)
        showToast("Đã cất vào Hộp Chờ & Ủ ý tưởng (nhắc lại Chủ Nhật)")
    }

    func activateFromSomeday(_ task: ReminderTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isSomeday = false
        if tasks[idx].dueDate < Date() {
            tasks[idx].dueDate = Date().addingTimeInterval(3 * 3600)
        }
        tasks[idx].updatedAt = Date()
        store.saveTasks(tasks)
        NotificationManager.shared.scheduleNotifications(for: tasks[idx])
        showToast("Đã đưa việc ra danh sách tuần này!")
    }

    // MARK: - Sticky Note & Quick Home Note Mutations

    func saveQuickHomeNote(
        title: String,
        content: String,
        color: StickyNoteColor,
        pinToWidget: Bool,
        scheduledDate: Date?
    ) {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty || !trimmedTitle.isEmpty else { return }

        var linkedTaskID: UUID?
        if let dueDate = scheduledDate {
            let taskTitle = trimmedTitle.isEmpty
                ? String(trimmedContent.split(separator: "\n").first ?? "Ghi chú nhắc việc")
                : trimmedTitle
            let parsed = VietnameseNLPParser.parse(taskTitle)
            let isSoon = dueDate.timeIntervalSinceNow <= 30 * 60
            let newTask = ReminderTask(
                title: taskTitle,
                notes: trimmedTitle.isEmpty ? "" : trimmedContent,
                dueDate: dueDate,
                priority: isSoon ? .urgent : .high,
                repeatRule: parsed.repeatRule,
                advanceAlerts: preferences.defaultAdvanceAlerts,
                alarmSound: preferences.defaultSound,
                isTimeSensitive: preferences.defaultTimeSensitive,
                snoozeMinutes: preferences.defaultSnoozeMinutes,
                tags: ["Ghi chú nhanh"],
                energyLevel: parsed.energyLevel,
                estimatedMinutes: parsed.estimatedMinutes,
                contextCategory: parsed.contextCategory,
                contextTrigger: parsed.contextTrigger
            )
            tasks.insert(newTask, at: 0)
            store.saveTasks(tasks)
            NotificationManager.shared.scheduleNotifications(for: newTask)
            linkedTaskID = newTask.id
        }

        if pinToWidget {
            for idx in notes.indices where notes[idx].isPinnedToWidget {
                notes[idx].pinOrder += 1
            }
        }

        let note = StickyNote(
            title: trimmedTitle,
            content: trimmedContent.isEmpty ? trimmedTitle : trimmedContent,
            color: color,
            isPinnedToWidget: pinToWidget,
            pinOrder: 0,
            linkedTaskId: linkedTaskID
        )
        notes.insert(note, at: 0)
        store.saveNotes(notes)
        if pinToWidget {
            store.selectedWidgetNoteIndex = 0
        }
        FeedbackService.shared.gentleTap()
        syncLiveActivityIfNeeded()

        if linkedTaskID != nil {
            showToast("Đã lưu ghi chú, ghim màn hình chính và đặt chuông!")
        } else if pinToWidget {
            showToast("Đã lưu và ghim lên màn hình chính!")
        } else {
            showToast("Đã lưu ghi chú!")
        }
    }

    func upsertNote(_ note: StickyNote) {
        var mutable = note
        mutable.updatedAt = Date()
        if let idx = notes.firstIndex(where: { $0.id == mutable.id }) {
            notes[idx] = mutable
        } else {
            notes.insert(mutable, at: 0)
        }
        store.saveNotes(notes)
        showToast("Đã cập nhật ghi chú")
    }

    func togglePinNote(_ note: StickyNote) {
        guard let idx = notes.firstIndex(where: { $0.id == note.id }) else { return }
        notes[idx].isPinnedToWidget.toggle()
        if notes[idx].isPinnedToWidget {
            for i in notes.indices where i != idx && notes[i].isPinnedToWidget {
                notes[i].pinOrder += 1
            }
            notes[idx].pinOrder = 0
            store.selectedWidgetNoteIndex = 0
        }
        notes[idx].updatedAt = Date()
        store.saveNotes(notes)
        showToast(notes[idx].isPinnedToWidget ? "Đã ghim lên tiện ích màn hình chính" : "Đã bỏ ghim khỏi màn hình chính")
    }

    func deleteNote(_ note: StickyNote) {
        notes.removeAll { $0.id == note.id }
        store.saveNotes(notes)
    }

    func convertNoteToTask(_ note: StickyNote) {
        let draft = ReminderTask(
            title: note.displayTitle,
            notes: note.content,
            dueDate: Date().addingTimeInterval(3600),
            priority: .high,
            advanceAlerts: preferences.defaultAdvanceAlerts,
            alarmSound: preferences.defaultSound,
            isTimeSensitive: preferences.defaultTimeSensitive,
            snoozeMinutes: preferences.defaultSnoozeMinutes,
            tags: ["Từ ghi chú"]
        )
        editingTask = draft
    }

    // MARK: - Shared Lists & Accountability Ping

    func toggleSharedListItem(listID: UUID, itemID: UUID) {
        store.toggleSharedListItem(listID: listID, itemID: itemID)
        sharedLists = store.loadSharedLists()
        FeedbackService.shared.substepToggled()
    }

    func addSharedListItem(listID: UUID, title: String, assignee: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let idx = sharedLists.firstIndex(where: { $0.id == listID }) else { return }
        sharedLists[idx].items.append(SharedListItem(title: clean, assignee: assignee.trimmingCharacters(in: .whitespacesAndNewlines)))
        sharedLists[idx].updatedAt = Date()
        store.saveSharedLists(sharedLists)
        FeedbackService.shared.gentleTap()
    }

    func createSharedList(title: String, emoji: String, member: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        var members = ["Lê Tiến Dũng"]
        let extra = member.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty { members.append(extra) }
        let list = SharedList(title: clean, emoji: emoji.isEmpty ? "📋" : emoji, members: members)
        sharedLists.insert(list, at: 0)
        store.saveSharedLists(sharedLists)
        showToast("Đã tạo danh sách chia sẻ mới")
    }

    func accountabilityPingMessage(for task: ReminderTask) -> String {
        let buddy = task.accountabilityBuddyName?.isEmpty == false ? task.accountabilityBuddyName! : "bạn"
        let dueStr = task.dueDate.formatted(date: .abbreviated, time: .shortened)
        return "🔔 Nhắc nhẹ \(buddy) ơi! Việc chung \"\(task.title)\" sắp đến hạn lúc \(dueStr) rồi nhé. Cùng hoàn thành nào! 💪"
    }

    // MARK: - Theme Custom Photo

    func setCustomBackgroundPhoto(data: Data) {
        guard let img = UIImage(data: data) else { return }
        // Downscale cleanly to keep memory and App Group storage fast
        let maxSide: CGFloat = 1440
        let scale = min(1.0, maxSide / max(img.size.width, img.size.height))
        let targetSize = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in img.draw(in: CGRect(origin: .zero, size: targetSize)) }
        if let jpeg = resized.jpegData(compressionQuality: 0.82) {
            store.saveCustomBackgroundPhoto(jpeg)
            customBackgroundImage = resized
            updatePreferences { $0.theme.useCustomPhotoBackground = true }
            showToast("Đã đặt ảnh từ máy làm hình nền!")
        }
    }

    func clearCustomBackgroundPhoto() {
        store.removeCustomBackgroundPhoto()
        customBackgroundImage = nil
        updatePreferences { $0.theme.useCustomPhotoBackground = false }
        showToast("Đã xóa ảnh nền tùy chỉnh")
    }

    // MARK: - Focus Mode & Context

    func setActiveFocusCategory(_ category: ContextCategory?) {
        updatePreferences { $0.activeFocusCategory = category }
        FeedbackService.shared.gentleTap()
        if let category {
            showToast("Chế độ Tập trung: chỉ hiện việc \(category.title)")
        } else {
            showToast("Đang hiển thị tất cả công việc và cá nhân")
        }
    }

    func saveCurrentHomeLocation() {
        ContextTriggerService.shared.requestLocationAndSaveHome { [weak self] saved in
            guard let self else { return }
            if let saved {
                self.updatePreferences { $0.homeLocation = saved }
                self.showToast("Đã lưu vị trí nhà để nhắc tự động khi về!")
            } else {
                self.showToast("Hãy bật quyền Vị trí trong Cài đặt máy để dùng tính năng Về đến nhà")
            }
        }
    }

    // MARK: - Live Activity (Đảo trực tiếp)

    func toggleLiveActivity(for task: ReminderTask) {
        Task {
            if LiveActivityManager.shared.activeTaskID == task.id {
                await LiveActivityManager.shared.endAll()
                showToast("Đã tắt Đảo trực tiếp")
            } else {
                let outcome = await LiveActivityManager.shared.startOrUpdate(
                    for: task,
                    completedToday: completedTodayCount,
                    totalToday: totalTodayCount
                )
                switch outcome {
                case .startedNative:
                    showToast("Đang đếm ngược trên Đảo trực tiếp & màn hình khóa")
                case .startedInAppFallback(let reason):
                    showToast(reason)
                case .stopped:
                    showToast("Đã tắt Đảo trực tiếp")
                }
            }
        }
    }

    func endLiveActivity() {
        Task {
            await LiveActivityManager.shared.endAll()
            showToast("Đã tắt Đảo trực tiếp")
        }
    }

    func syncLiveActivityIfNeeded() {
        guard let activeID = LiveActivityManager.shared.activeTaskID,
              !LiveActivityManager.shared.isTwoMinuteMode else { return }
        Task {
            if let task = tasks.first(where: { $0.id == activeID && !$0.isCompleted }) {
                _ = await LiveActivityManager.shared.startOrUpdate(
                    for: task,
                    completedToday: completedTodayCount,
                    totalToday: totalTodayCount
                )
            } else if let next = nextUrgentDeadline, preferences.autoStartLiveActivity {
                _ = await LiveActivityManager.shared.startOrUpdate(
                    for: next,
                    completedToday: completedTodayCount,
                    totalToday: totalTodayCount
                )
            } else {
                await LiveActivityManager.shared.endAll()
            }
        }
    }

    // MARK: - Preferences

    func updatePreferences(_ update: (inout AppPreferences) -> Void) {
        update(&preferences)
        store.savePreferences(preferences)
    }

    // MARK: - Action Plans ("Kế hoạch" Action Track)

    var priorityPlan: ActionPlan? {
        plans.first(where: { $0.isPriority && !$0.isFullyCompleted })
            ?? plans.first(where: { !$0.isFullyCompleted })
            ?? plans.first
    }

    func upsertPlan(_ plan: ActionPlan) {
        if let idx = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[idx] = plan
        } else {
            if plan.isPriority {
                for i in plans.indices { plans[i].isPriority = false }
            }
            plans.insert(plan, at: 0)
        }
        store.savePlans(plans)
        if plan.autoFeedEnabled {
            let fed = store.autoFeedPlanStepsIntoToday()
            tasks = store.loadTasks()
            if fed > 0 {
                NotificationManager.shared.rescheduleAll(tasks: tasks)
            }
        }
        FeedbackService.shared.gentleTap()
        showToast("Đã lưu kế hoạch \"\(plan.title)\"")
    }

    func deletePlan(_ plan: ActionPlan) {
        plans.removeAll { $0.id == plan.id }
        store.savePlans(plans)
        showToast("Đã xóa kế hoạch")
    }

    func setPriorityPlan(_ plan: ActionPlan) {
        for i in plans.indices {
            plans[i].isPriority = (plans[i].id == plan.id)
        }
        store.savePlans(plans)
        FeedbackService.shared.gentleTap()
        showToast("Đã đặt \"\(plan.title)\" làm kế hoạch ưu tiên số 1")
    }

    func togglePlanAutoFeed(_ plan: ActionPlan) {
        guard let idx = plans.firstIndex(where: { $0.id == plan.id }) else { return }
        plans[idx].autoFeedEnabled.toggle()
        let enabled = plans[idx].autoFeedEnabled
        store.savePlans(plans)
        if enabled {
            let fed = store.autoFeedPlanStepsIntoToday()
            tasks = store.loadTasks()
            NotificationManager.shared.rescheduleAll(tasks: tasks)
            showToast(fed > 0 ? "Đã bật Tự bơm việc & đẩy \(fed) bước sang Hôm nay" : "Đã bật Tự bơm việc vào Hôm nay")
        } else {
            showToast("Đã tắt Tự bơm việc cho kế hoạch này")
        }
    }

    func togglePlanStep(planID: UUID, stepID: UUID) {
        let res = store.togglePlanStepCompletion(planID: planID, stepID: stepID)
        if let blocker = res.blockedByTitle {
            FeedbackService.shared.warningTap()
            showToast("⛓️ Cần hoàn thành trước: \"\(blocker)\"")
            return
        }
        plans = store.loadPlans()
        tasks = store.loadTasks()
        productivity = store.loadProductivity()

        if let unlocked = res.unlockedStageTitle {
            FeedbackService.shared.taskCompleted()
            let fed = store.autoFeedPlanStepsIntoToday()
            if fed > 0 {
                tasks = store.loadTasks()
                NotificationManager.shared.rescheduleAll(tasks: tasks)
            }
            showToast("🎉 Hoàn thành 100% chặng! Đã mở khóa \(unlocked)")
        } else if res.updatedPlan != nil {
            FeedbackService.shared.substepToggled()
            let fed = store.autoFeedPlanStepsIntoToday()
            if fed > 0 {
                tasks = store.loadTasks()
                NotificationManager.shared.rescheduleAll(tasks: tasks)
            }
        }
    }

    func runAutoFeedNow() {
        let count = store.autoFeedPlanStepsIntoToday()
        tasks = store.loadTasks()
        if count > 0 {
            NotificationManager.shared.rescheduleAll(tasks: tasks)
            FeedbackService.shared.gentleTap()
            showToast("🚀 Đã bơm \(count) bước nhỏ nhất sang danh sách Hôm nay!")
        } else {
            showToast("Các bước ưu tiên hôm nay đã có sẵn trong danh sách Hôm nay")
        }
    }

    func smartReschedulePlan(_ plan: ActionPlan) {
        guard let idx = plans.firstIndex(where: { $0.id == plan.id }) else { return }
        let moved = plans[idx].smartReschedule(from: Date())
        store.savePlans(plans)
        FeedbackService.shared.gentleTap()
        showToast("✨ Đã rải đều \(moved) bước vào các ngày trống sắp tới!")
    }

    func logMinimumViableDay(for plan: ActionPlan) {
        guard let idx = plans.firstIndex(where: { $0.id == plan.id }) else { return }
        let added = plans[idx].logMinimumViableDay(on: Date())
        store.savePlans(plans)
        if added {
            store.recordProductivityEvent(isSnooze: false, isHighPriority: true)
            productivity = store.loadProductivity()
            FeedbackService.shared.taskCompleted()
            showToast("🌱 Tuyệt vời! Đã giữ mạch Ngày tối thiểu (\(plan.minimumViableMinutes)p) hôm nay")
        } else {
            showToast("Bạn đã hoàn thành Ngày tối thiểu hôm nay rồi!")
        }
    }

    func updatePlanAnchorNote(planID: UUID, note: String) {
        guard let idx = plans.firstIndex(where: { $0.id == planID }) else { return }
        plans[idx].anchorNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        store.savePlans(plans)
        showToast("Đã cập nhật ghi chú \"Vì sao bắt đầu?\"")
    }

    func savePlanAnchorPhoto(planID: UUID, data: Data) {
        guard let idx = plans.firstIndex(where: { $0.id == planID }),
              let filename = store.savePlanAnchorImage(data, for: planID) else { return }
        plans[idx].anchorImageFilename = filename
        store.savePlans(plans)
        showToast("Đã ghim ảnh truyền cảm hứng đầu kế hoạch!")
    }

    func loadPlanAnchorImage(for plan: ActionPlan) -> UIImage? {
        guard let filename = plan.anchorImageFilename,
              let data = store.loadPlanAnchorImageData(filename: filename) else {
            return nil
        }
        return UIImage(data: data)
    }

    func startPlanFocusSession(plan: ActionPlan, step: PlanStep, durationMinutes: Int? = nil) {
        if let blocker = plan.blockerStepTitle(for: step) {
            FeedbackService.shared.warningTap()
            showToast("⛓️ Chưa tới lượt — hãy xong \"\(blocker)\" trước")
            return
        }
        FeedbackService.shared.gentleTap()
        Task {
            let result = await LiveActivityManager.shared.startPlanFocusSession(
                plan: plan,
                step: step,
                durationMinutes: durationMinutes,
                completedToday: completedTodayCount,
                totalToday: totalTodayCount
            )
            switch result {
            case .startedNative:
                showToast("🎯 Bắt đầu Phiên tập trung \(durationMinutes ?? step.estimatedMinutes)p trên Đảo trực tiếp!")
            case .startedInAppFallback(let reason):
                showToast(reason)
            case .stopped:
                break
            }
        }
    }

    func triggerPlanFocusCheckIn() {
        let mgr = LiveActivityManager.shared
        guard mgr.isPlanFocusSession,
              let planID = mgr.activePlanFocusID,
              let stepID = mgr.activePlanFocusStepID else {
            return
        }
        let title = mgr.activePlanFocusTitle ?? "Bước kế hoạch"
        pendingFocusCheckIn = PlanFocusCheckIn(planID: planID, stepID: stepID, stepTitle: title)
    }

    func completePendingFocusCheckIn() {
        guard let checkIn = pendingFocusCheckIn else { return }
        pendingFocusCheckIn = nil
        togglePlanStep(planID: checkIn.planID, stepID: checkIn.stepID)
        endLiveActivity()
    }

    func extendPendingFocusBy5Minutes() {
        guard let checkIn = pendingFocusCheckIn,
              let plan = plans.first(where: { $0.id == checkIn.planID }),
              let step = plan.allSteps.first(where: { $0.id == checkIn.stepID }) else {
            pendingFocusCheckIn = nil
            return
        }
        pendingFocusCheckIn = nil
        startPlanFocusSession(plan: plan, step: step, durationMinutes: 5)
    }

    // MARK: - Deep Link Handling

    func handleDeepLink(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        reloadFromStore()

        switch link {
        case .quickNote:
            selectedTab = 0
            selectedHomeSection = .overview
            isShowingQuickNoteSheet = true
        case .quickTask:
            selectedTab = 0
            selectedHomeSection = .calendarTasks
            openNewTaskSheet()
        case .voiceCapture:
            selectedTab = 0
            openInstantVoiceReminder()
        case .note(let id):
            selectedTab = 0
            selectedHomeSection = .notes
            if let note = notes.first(where: { $0.id == id }) {
                editingNote = note
            } else {
                isShowingQuickNoteSheet = true
            }
        case .task(let id):
            selectedTab = 0
            selectedHomeSection = .calendarTasks
            if let task = tasks.first(where: { $0.id == id }) {
                editingTask = task
            }
        case .microStart(let id):
            selectedTab = 0
            selectedHomeSection = .overview
            if let task = tasks.first(where: { $0.id == id }) {
                startTwoMinuteMicroStart(for: task)
            }
        case .sharedList:
            selectedTab = 1
        case .sharedCapture(let sharedURL, let title):
            selectedTab = 0
            selectedHomeSection = .overview
            let task = ReminderTask(
                title: title.isEmpty ? "Xem lại liên kết đã chia sẻ" : title,
                notes: sharedURL,
                dueDate: Calendar.current.date(bySettingHour: 20, minute: 30, second: 0, of: Date()) ?? Date().addingTimeInterval(3600),
                priority: .medium,
                tags: ["Liên kết"],
                energyLevel: .quick,
                estimatedMinutes: 10,
                contextCategory: .personal,
                attachedURL: sharedURL
            )
            upsertTask(task)
        case .planTab:
            selectedTab = 1
        case .planFocus(let planID, let stepID):
            selectedTab = 1
            if let plan = plans.first(where: { $0.id == planID }),
               let step = plan.allSteps.first(where: { $0.id == stepID }) {
                startPlanFocusSession(plan: plan, step: step)
            }
        }
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            if self.toastMessage == message {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }
}
