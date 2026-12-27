import Foundation

#if canImport(ActivityKit)
import ActivityKit

struct DeadlineActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var taskTitle: String
        var dueDate: Date
        var priorityRaw: String
        var isUrgent: Bool
        var completedToday: Int
        var totalToday: Int
        var isTwoMinuteMode: Bool

        init(
            taskTitle: String,
            dueDate: Date,
            priorityRaw: String,
            isUrgent: Bool,
            completedToday: Int,
            totalToday: Int,
            isTwoMinuteMode: Bool = false
        ) {
            self.taskTitle = taskTitle
            self.dueDate = dueDate
            self.priorityRaw = priorityRaw
            self.isUrgent = isUrgent
            self.completedToday = completedToday
            self.totalToday = totalToday
            self.isTwoMinuteMode = isTwoMinuteMode
        }
    }

    var taskID: String
    var categoryLabel: String
}
#endif
