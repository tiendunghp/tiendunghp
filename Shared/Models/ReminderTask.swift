import Foundation
import SwiftUI

enum TaskPriority: String, Codable, CaseIterable, Identifiable {
    case low
    case medium
    case high
    case urgent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: return "Thấp"
        case .medium: return "Trung bình"
        case .high: return "Cao"
        case .urgent: return "Khẩn cấp"
        }
    }

    var iconName: String {
        switch self {
        case .low: return "arrow.down.circle.fill"
        case .medium: return "equal.circle.fill"
        case .high: return "exclamationmark.circle.fill"
        case .urgent: return "flame.fill"
        }
    }

    var color: Color {
        switch self {
        case .low: return .blue
        case .medium: return .teal
        case .high: return .orange
        case .urgent: return .red
        }
    }

    var sortWeight: Int {
        switch self {
        case .urgent: return 3
        case .high: return 2
        case .medium: return 1
        case .low: return 0
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "Không lặp"
        case .daily: return "Hàng ngày"
        case .weekly: return "Hàng tuần"
        case .monthly: return "Hàng tháng"
        }
    }

    var shortLabel: String? {
        switch self {
        case .none: return nil
        case .daily: return "Mỗi ngày"
        case .weekly: return "Mỗi tuần"
        case .monthly: return "Mỗi tháng"
        }
    }

    func nextDate(after date: Date, calendar: Calendar = .current) -> Date? {
        switch self {
        case .none:
            return nil
        case .daily:
            return calendar.date(byAdding: .day, value: 1, to: date)
        case .weekly:
            return calendar.date(byAdding: .weekOfYear, value: 1, to: date)
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date)
        }
    }
}

enum AdvanceReminder: Int, Codable, CaseIterable, Identifiable, Hashable {
    case fifteenMinutes = 15
    case oneHour = 60
    case oneDay = 1440

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .fifteenMinutes: return "Trước 15 phút"
        case .oneHour: return "Trước 1 giờ"
        case .oneDay: return "Trước 1 ngày"
        }
    }

    var shortTitle: String {
        switch self {
        case .fifteenMinutes: return "-15p"
        case .oneHour: return "-1g"
        case .oneDay: return "-1n"
        }
    }

    var timeInterval: TimeInterval {
        TimeInterval(rawValue * 60)
    }
}

enum AlarmSoundOption: String, Codable, CaseIterable, Identifiable {
    case gentleChime = "gentle_chime.wav"
    case crystalBell = "crystal_bell.wav"
    case urgentPulse = "urgent_pulse.wav"
    case morningMarimba = "morning_marimba.wav"
    case classicAlarm = "classic_alarm.wav"
    case systemDefault = "default"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gentleChime: return "Chuông gió dịu nhẹ"
        case .crystalBell: return "Chuông pha lê"
        case .urgentPulse: return "Báo hạn khẩn cấp"
        case .morningMarimba: return "Nhạc chuông buổi sáng"
        case .classicAlarm: return "Báo thức cổ điển"
        case .systemDefault: return "Mặc định điện thoại"
        }
    }

    var subtitle: String {
        switch self {
        case .gentleChime: return "Êm dịu cho việc thường ngày"
        case .crystalBell: return "Trong trẻo, dễ nghe"
        case .urgentPulse: return "Nhịp dồn dập cho hạn chót gấp"
        case .morningMarimba: return "Tươi sáng, rõ ràng"
        case .classicAlarm: return "Tiếng bíp báo thức mạnh"
        case .systemDefault: return "Âm thanh thông báo mặc định của máy"
        }
    }

    var resourceName: String? {
        guard self != .systemDefault else { return nil }
        return rawValue.replacingOccurrences(of: ".wav", with: "")
    }
}

struct ReminderTask: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: Date
    var isCompleted: Bool
    var completedAt: Date?
    var priority: TaskPriority
    var repeatRule: RepeatRule
    var advanceAlerts: [AdvanceReminder]
    var alarmSound: AlarmSoundOption
    var isTimeSensitive: Bool
    var snoozeMinutes: Int
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        dueDate: Date,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        priority: TaskPriority = .medium,
        repeatRule: RepeatRule = .none,
        advanceAlerts: [AdvanceReminder] = [.fifteenMinutes],
        alarmSound: AlarmSoundOption = .gentleChime,
        isTimeSensitive: Bool = false,
        snoozeMinutes: Int = 10,
        tags: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.priority = priority
        self.repeatRule = repeatRule
        self.advanceAlerts = advanceAlerts
        self.alarmSound = alarmSound
        self.isTimeSensitive = isTimeSensitive
        self.snoozeMinutes = snoozeMinutes
        self.tags = tags
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isOverdue: Bool {
        !isCompleted && dueDate < Date()
    }

    var isDueToday: Bool {
        Calendar.current.isDateInToday(dueDate)
    }

    func formattedCountdown(from reference: Date = Date()) -> String {
        let delta = dueDate.timeIntervalSince(reference)
        let absDelta = Int(abs(delta))
        let days = absDelta / 86_400
        let hours = (absDelta % 86_400) / 3_600
        let minutes = (absDelta % 3_600) / 60
        let seconds = absDelta % 60

        let text: String
        if days > 0 {
            text = "\(days) ngày \(hours)g"
        } else if hours > 0 {
            text = "\(hours)g \(minutes)p"
        } else if minutes > 0 {
            text = "\(minutes)p \(seconds)s"
        } else {
            text = "\(seconds)s"
        }

        return delta < 0 ? "Quá hạn \(text)" : "Còn \(text)"
    }
}
