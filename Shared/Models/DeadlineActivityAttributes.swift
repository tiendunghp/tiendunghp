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
    }

    var taskID: String
    var categoryLabel: String
}
#endif
