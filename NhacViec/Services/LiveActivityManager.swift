import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var activeTaskID: UUID?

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
            } else {
                activeTaskID = nil
            }
        }
        #endif
    }

    func startOrUpdate(for task: ReminderTask, completedToday: Int, totalToday: Int) {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *), ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = DeadlineActivityAttributes.ContentState(
            taskTitle: task.title,
            dueDate: task.dueDate,
            priorityRaw: task.priority.rawValue,
            isUrgent: task.isTimeSensitive || task.priority == .urgent,
            completedToday: completedToday,
            totalToday: max(totalToday, 1)
        )

        Task {
            for activity in Activity<DeadlineActivityAttributes>.activities {
                if activity.attributes.taskID == task.id.uuidString {
                    await activity.update(ActivityContent(state: state, staleDate: task.dueDate.addingTimeInterval(3600)))
                    await MainActor.run { self.activeTaskID = task.id }
                    return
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
                    content: ActivityContent(state: state, staleDate: task.dueDate.addingTimeInterval(3600)),
                    pushType: nil
                )
                await MainActor.run { self.activeTaskID = task.id }
            } catch {
                // Live Activities unavailable on unsupported simulators or disabled by user.
            }
        }
        #endif
    }

    func endAll() {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        Task {
            for activity in Activity<DeadlineActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            await MainActor.run { self.activeTaskID = nil }
        }
        #endif
    }
}
