import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

enum LiveActivityResult {
    case startedNative
    case startedInAppFallback(reason: String)
    case stopped
}

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var activeTaskID: UUID?
    @Published var activeTask: ReminderTask?
    @Published var isTwoMinuteMode: Bool = false
    @Published var twoMinuteEndDate: Date? = nil
    @Published var activePlanFocusID: UUID? = nil
    @Published var activePlanFocusStepID: UUID? = nil
    @Published var activePlanFocusTitle: String? = nil
    @Published var activePlanFocusEndDate: Date? = nil
    @Published var isNativeActivityRunning: Bool = false
    @Published var lastDiagnosticNote: String?

    private init() {
        refreshActiveState()
    }

    var isSupported: Bool {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            return ActivityAuthorizationInfo().areActivitiesEnabled
        }
        #endif
        return false
    }

    var isPlanFocusSession: Bool {
        activePlanFocusID != nil && activePlanFocusStepID != nil
    }

    var activeCountdownTargetDate: Date? {
        if isPlanFocusSession, let end = activePlanFocusEndDate {
            return end
        }
        if isTwoMinuteMode, let end = twoMinuteEndDate {
            return end
        }
        return activeTask?.dueDate
    }

    func refreshActiveState() {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            if let current = Activity<DeadlineActivityAttributes>.activities.first,
               let uuid = UUID(uuidString: current.attributes.taskID) {
                activeTaskID = uuid
                isNativeActivityRunning = true
                return
            }
        }
        #endif
        isNativeActivityRunning = false
    }

    @discardableResult
    func startTwoMinuteMicroStart(for task: ReminderTask, completedToday: Int, totalToday: Int) async -> LiveActivityResult {
        clearPlanFocusMetadata()
        let endDate = Date().addingTimeInterval(120)
        isTwoMinuteMode = true
        twoMinuteEndDate = endDate
        return await startOrUpdate(
            for: task,
            completedToday: completedToday,
            totalToday: totalToday,
            overrideDueDate: endDate,
            twoMinuteMode: true
        )
    }

    @discardableResult
    func startPlanFocusSession(
        plan: ActionPlan,
        step: PlanStep,
        durationMinutes: Int? = nil,
        completedToday: Int,
        totalToday: Int
    ) async -> LiveActivityResult {
        let mins = max(1, durationMinutes ?? step.estimatedMinutes)
        let endDate = Date().addingTimeInterval(TimeInterval(mins * 60))
        activePlanFocusID = plan.id
        activePlanFocusStepID = step.id
        activePlanFocusTitle = step.title
        activePlanFocusEndDate = endDate
        isTwoMinuteMode = false
        twoMinuteEndDate = nil

        let syntheticTask = ReminderTask(
            id: step.id,
            title: "\(plan.emoji) \(step.title)",
            notes: "Phiên tập trung Kế hoạch: \(plan.title)",
            dueDate: endDate,
            priority: .high,
            tags: ["Tập trung Kế hoạch"]
        )
        return await startOrUpdate(
            for: syntheticTask,
            completedToday: completedToday,
            totalToday: totalToday,
            overrideDueDate: endDate,
            twoMinuteMode: false,
            keepPlanFocusMetadata: true
        )
    }

    private func clearPlanFocusMetadata() {
        activePlanFocusID = nil
        activePlanFocusStepID = nil
        activePlanFocusTitle = nil
        activePlanFocusEndDate = nil
    }

    @discardableResult
    func startOrUpdate(
        for task: ReminderTask,
        completedToday: Int,
        totalToday: Int,
        overrideDueDate: Date? = nil,
        twoMinuteMode: Bool = false,
        keepPlanFocusMetadata: Bool = false
    ) async -> LiveActivityResult {
        if !keepPlanFocusMetadata {
            clearPlanFocusMetadata()
        }
        activeTaskID = task.id
        activeTask = task
        isTwoMinuteMode = twoMinuteMode
        twoMinuteEndDate = twoMinuteMode ? (overrideDueDate ?? Date().addingTimeInterval(120)) : nil

        let targetDate = overrideDueDate ?? task.dueDate

        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else {
            let reason = isPlanFocusSession
                ? "Đang chạy Phiên tập trung Kế hoạch trên Đảo trực tiếp!"
                : (twoMinuteMode ? "Bắt đầu đếm ngược 120 giây làm thử!" : "Đang hiển thị Đảo trực tiếp trong ứng dụng.")
            isNativeActivityRunning = false
            lastDiagnosticNote = reason
            return .startedInAppFallback(reason: reason)
        }

        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            let reason = isPlanFocusSession
                ? "Đang chạy Phiên tập trung Kế hoạch trên Đảo trực tiếp!"
                : (twoMinuteMode ? "Đang đếm ngược 2 phút (120 giây) trên Đảo trực tiếp!" : "Đã bật Đảo trực tiếp trong ứng dụng. Bật Hoạt động trực tiếp trong Cài đặt để hiện ngoài màn hình khóa.")
            isNativeActivityRunning = false
            lastDiagnosticNote = reason
            return .startedInAppFallback(reason: reason)
        }

        let state = DeadlineActivityAttributes.ContentState(
            taskTitle: isPlanFocusSession ? "Tập trung: \(activePlanFocusTitle ?? task.title)" : (twoMinuteMode ? "Làm thử 2p: \(task.title)" : task.title),
            dueDate: targetDate,
            priorityRaw: task.priority.rawValue,
            isUrgent: isPlanFocusSession || twoMinuteMode || task.isTimeSensitive || task.priority == .urgent,
            completedToday: completedToday,
            totalToday: max(totalToday, 1),
            isTwoMinuteMode: twoMinuteMode || isPlanFocusSession
        )
        let safeStaleDate = max(Date(), targetDate).addingTimeInterval(3600)

        for activity in Activity<DeadlineActivityAttributes>.activities {
            if activity.attributes.taskID == task.id.uuidString {
                await activity.update(ActivityContent(state: state, staleDate: safeStaleDate))
                isNativeActivityRunning = true
                lastDiagnosticNote = nil
                return .startedNative
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }

        let attributes = DeadlineActivityAttributes(
            taskID: task.id.uuidString,
            categoryLabel: isPlanFocusSession ? "Tập trung Kế hoạch" : (twoMinuteMode ? "Làm thử 2 phút" : (task.tags.first ?? "Báo hạn"))
        )
        do {
            _ = try Activity<DeadlineActivityAttributes>.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: safeStaleDate),
                pushType: nil
            )
            isNativeActivityRunning = true
            lastDiagnosticNote = nil
            return .startedNative
        } catch {
            let reason = isPlanFocusSession
                ? "Đang chạy Phiên tập trung Kế hoạch trên Đảo trực tiếp!"
                : (twoMinuteMode ? "Đang đếm ngược 120 giây trên Đảo trực tiếp!" : "Đã bật Đảo trực tiếp trong ứng dụng.")
            isNativeActivityRunning = false
            lastDiagnosticNote = reason
            return .startedInAppFallback(reason: reason)
        }
        #else
        let reason = "Đang hiển thị Đảo trực tiếp trong ứng dụng."
        isNativeActivityRunning = false
        lastDiagnosticNote = reason
        return .startedInAppFallback(reason: reason)
        #endif
    }

    func endAll() async {
        activeTaskID = nil
        activeTask = nil
        isTwoMinuteMode = false
        twoMinuteEndDate = nil
        clearPlanFocusMetadata()
        isNativeActivityRunning = false
        lastDiagnosticNote = nil
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        for activity in Activity<DeadlineActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
