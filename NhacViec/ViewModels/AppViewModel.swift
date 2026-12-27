import Foundation
import SwiftUI

enum TaskFilter: String, CaseIterable, Identifiable {
    case active = "Cần làm"
    case today = "Hôm nay"
    case overdue = "Quá hạn"
    case upcoming = "Sắp tới"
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

@MainActor
final class AppViewModel: ObservableObject {
    @Published var tasks: [ReminderTask] = []
    @Published var notes: [StickyNote] = []
    @Published var preferences: AppPreferences = AppPreferences()

    @Published var selectedTab: Int = 0
    @Published var taskFilter: TaskFilter = .active
    @Published var searchQuery: String = ""

    // Modal / Sheet presentation triggered by UI or Home Screen Widget DeepLink
    @Published var isShowingQuickNoteSheet: Bool = false
    @Published var editingTask: ReminderTask?
    @Published var isCreatingNewTask: Bool = false
    @Published var editingNote: StickyNote?

    // Toast feedback banner
    @Published var toastMessage: String?

    private let store: AppGroupStore

    init(store: AppGroupStore = .shared) {
        self.store = store
        store.seedIfNeeded()
        reloadFromStore()
        NotificationManager.shared.configureCategories()
        NotificationManager.shared.refreshAuthorizationStatus()
    }

    func reloadFromStore() {
        tasks = store.loadTasks()
        notes = store.loadNotes()
        preferences = store.loadPreferences()
        LiveActivityManager.shared.refreshActiveState()
        if let activeID = LiveActivityManager.shared.activeTaskID {
            LiveActivityManager.shared.activeTask = tasks.first(where: { $0.id == activeID && !$0.isCompleted })
        }
    }

    // MARK: - Computed Views

    var nextUrgentDeadline: ReminderTask? {
        tasks
            .filter { !$0.isCompleted }
            .sorted {
                if $0.isOverdue != $1.isOverdue { return $0.isOverdue }
                return $0.dueDate < $1.dueDate
            }
            .first
    }

    var todayTasks: [ReminderTask] {
        tasks
            .filter { !$0.isCompleted && ($0.isDueToday || $0.isOverdue) }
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
            base = tasks.filter { !$0.isCompleted }
        case .today:
            base = tasks.filter { !$0.isCompleted && ($0.isDueToday || $0.isOverdue) }
        case .overdue:
            base = tasks.filter { $0.isOverdue }
        case .upcoming:
            base = tasks.filter { !$0.isCompleted && !$0.isDueToday && !$0.isOverdue }
        case .completed:
            base = tasks.filter { $0.isCompleted }
        }

        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let searched = query.isEmpty ? base : base.filter {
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
        NotificationManager.shared.scheduleNotifications(for: mutable)
        syncLiveActivityIfNeeded()
        showToast("Đã lưu nhắc việc và đặt chuông báo")
    }

    func toggleTask(_ task: ReminderTask) {
        let result = store.toggleTaskCompletion(id: task.id)
        reloadFromStore()

        if let updated = result.updatedTask {
            if updated.isCompleted {
                NotificationManager.shared.cancelNotifications(for: updated.id)
                if result.spawnedNext != nil {
                    showToast("Đã xong! Đã tự tạo lịch lặp tiếp theo")
                } else {
                    showToast("Đã hoàn thành: \(updated.title)")
                }
            } else {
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
            syncLiveActivityIfNeeded()
            showToast("Đã báo lại sau \(minutes) phút")
        }
    }

    func deleteTask(_ task: ReminderTask) {
        NotificationManager.shared.cancelNotifications(for: task.id)
        tasks.removeAll { $0.id == task.id }
        store.saveTasks(tasks)
        syncLiveActivityIfNeeded()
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
            let isSoon = dueDate.timeIntervalSinceNow <= 30 * 60
            let newTask = ReminderTask(
                title: taskTitle,
                notes: trimmedTitle.isEmpty ? "" : trimmedContent,
                dueDate: dueDate,
                priority: isSoon ? .urgent : .high,
                repeatRule: .none,
                advanceAlerts: preferences.defaultAdvanceAlerts,
                alarmSound: preferences.defaultSound,
                isTimeSensitive: preferences.defaultTimeSensitive,
                snoozeMinutes: preferences.defaultSnoozeMinutes,
                tags: ["Ghi chú nhanh"]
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
        guard let activeID = LiveActivityManager.shared.activeTaskID else { return }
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

    // MARK: - Deep Link Handling from Home Screen Widgets

    func handleDeepLink(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        reloadFromStore()

        switch link {
        case .quickNote:
            selectedTab = 0
            isShowingQuickNoteSheet = true
        case .quickTask:
            selectedTab = 1
            isCreatingNewTask = true
        case .note(let id):
            selectedTab = 2
            if let note = notes.first(where: { $0.id == id }) {
                editingNote = note
            } else {
                isShowingQuickNoteSheet = true
            }
        case .task(let id):
            selectedTab = 1
            if let task = tasks.first(where: { $0.id == id }) {
                editingTask = task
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
