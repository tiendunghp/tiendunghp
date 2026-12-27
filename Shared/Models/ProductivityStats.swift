import Foundation

struct ProductivityLogEntry: Identifiable, Codable, Equatable {
    var id: UUID
    var timestamp: Date
    var hour: Int
    var isSnooze: Bool
    var isHighPriority: Bool

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        isSnooze: Bool = false,
        isHighPriority: Bool = false,
        calendar: Calendar = .current
    ) {
        self.id = id
        self.timestamp = timestamp
        self.hour = calendar.component(.hour, from: timestamp)
        self.isSnooze = isSnooze
        self.isHighPriority = isHighPriority
    }
}

struct StreakState: Codable, Equatable {
    var currentStreak: Int = 3
    var longestStreak: Int = 7
    var freezeDaysAvailable: Int = 2
    var lastQualifiedDayKey: String? = nil
    var usedFreezeDayKeys: [String] = []
    var dailyTopGoal: Int = 3
}

struct ProductivityData: Codable, Equatable {
    var streak: StreakState = StreakState()
    var logs: [ProductivityLogEntry] = []

    /// Hourly buckets grouped into 6 readable 4-hour time slots across the day.
    struct TimeSlotMetric: Identifiable {
        let id: Int
        let label: String
        let startHour: Int
        let endHour: Int
        let completedCount: Int
        let snoozedCount: Int
    }

    func timeSlotMetrics() -> [TimeSlotMetric] {
        let slots: [(Int, String, Int, Int)] = [
            (0, "6g–9g", 6, 9),
            (1, "9g–12g", 9, 12),
            (2, "12g–15g", 12, 15),
            (3, "15g–18g", 15, 18),
            (4, "18g–21g", 18, 21),
            (5, "21g–24g", 21, 24)
        ]
        return slots.map { id, label, start, end in
            let slotLogs = logs.filter { $0.hour >= start && $0.hour < end }
            return TimeSlotMetric(
                id: id,
                label: label,
                startHour: start,
                endHour: end,
                completedCount: slotLogs.filter { !$0.isSnooze }.count,
                snoozedCount: slotLogs.filter(\.isSnooze).count
            )
        }
    }

    var peakProductivityInsight: String {
        let metrics = timeSlotMetrics()
        let best = metrics.max(by: { $0.completedCount < $1.completedCount })
        let mostSnoozed = metrics.max(by: { $0.snoozedCount < $1.snoozedCount })

        if let best, best.completedCount > 0 {
            if let mostSnoozed, mostSnoozed.snoozedCount > 0, mostSnoozed.id != best.id {
                return "Bạn hoàn thành việc khó nhanh nhất khung \(best.label) và hay trì hoãn vào khung \(mostSnoozed.label). Gợi ý đặt nhắc việc quan trọng lúc \(best.startHour):00."
            }
            return "Khung giờ vàng năng suất của bạn là \(best.label). Nên ưu tiên xếp việc tập trung sâu vào khung giờ này."
        }
        return "Hoàn thành thêm vài việc nữa để ứng dụng phân tích khung giờ năng suất tối ưu của riêng bạn."
    }

    var suggestedOptimalHour: Int {
        let best = timeSlotMetrics().max(by: { $0.completedCount < $1.completedCount })
        if let best, best.completedCount > 0 { return best.startHour }
        return 9
    }

    static func sampleData(now: Date = Date()) -> ProductivityData {
        let cal = Calendar.current
        var entries: [ProductivityLogEntry] = []
        let completionHours = [9, 9, 10, 10, 10, 11, 14, 15, 9, 10, 8, 19, 20]
        let snoozeHours = [16, 16, 17, 17, 16, 21]
        for (idx, h) in completionHours.enumerated() {
            let dayOffset = -(idx % 7)
            if let d = cal.date(byAdding: .day, value: dayOffset, to: now),
               let ts = cal.date(bySettingHour: h, minute: 15, second: 0, of: d) {
                entries.append(ProductivityLogEntry(timestamp: ts, isSnooze: false, isHighPriority: h <= 11, calendar: cal))
            }
        }
        for (idx, h) in snoozeHours.enumerated() {
            let dayOffset = -(idx % 6)
            if let d = cal.date(byAdding: .day, value: dayOffset, to: now),
               let ts = cal.date(bySettingHour: h, minute: 30, second: 0, of: d) {
                entries.append(ProductivityLogEntry(timestamp: ts, isSnooze: true, isHighPriority: false, calendar: cal))
            }
        }
        return ProductivityData(
            streak: StreakState(currentStreak: 4, longestStreak: 9, freezeDaysAvailable: 2),
            logs: entries
        )
    }
}
