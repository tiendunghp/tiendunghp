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

    /// Tracks the currently monitored task (drives both native Dynamic Island/Lock Screen AND the in-app floating Đảo trực tiếp pill).
    @Published var activeTaskID: UUID?
    @Published var activeTask: ReminderTask?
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
    func startOrUpdate(for task: ReminderTask, completedToday: Int, totalToday: Int) async -> LiveActivityResult {
        // Always activate the live countdown pill inside the app immediately so the user gets instant visual feedback.
        activeTaskID = task.id
        activeTask = task

        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else {
            let reason = "Thiết bị chưa hỗ trợ Hoạt động trực tiếp ngoài màn hình khóa; đang hiển thị Đảo trực tiếp trong ứng dụng."
            isNativeActivityRunning = false
            lastDiagnosticNote = reason
            return .startedInAppFallback(reason: reason)
        }

        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            let reason = "Đã bật Đảo trực tiếp trong ứng dụng. Để hiện ngoài màn hình khóa, hãy bật Hoạt động trực tiếp trong Cài đặt."
            isNativeActivityRunning = false
            lastDiagnosticNote = reason
            return .startedInAppFallback(reason: reason)
        }

        let state = DeadlineActivityAttributes.ContentState(
            taskTitle: task.title,
            dueDate: task.dueDate,
            priorityRaw: task.priority.rawValue,
            isUrgent: task.isTimeSensitive || task.priority == .urgent,
            completedToday: completedToday,
            totalToday: max(totalToday, 1)
        )
        let safeStaleDate = max(Date(), task.dueDate).addingTimeInterval(3600)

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
            categoryLabel: task.tags.first ?? "Báo hạn"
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
            let reason = "Đã bật Đảo trực tiếp trong ứng dụng (chứng chỉ ký miễn phí giới hạn Hoạt động trực tiếp ngoài màn hình khóa)."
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
