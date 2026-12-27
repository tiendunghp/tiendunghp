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

enum EnergyLevel: String, Codable, CaseIterable, Identifiable {
    case quick
    case medium
    case deep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quick: return "Nhanh (<5p)"
        case .medium: return "Trung bình"
        case .deep: return "Tập trung sâu"
        }
    }

    var shortTitle: String {
        switch self {
        case .quick: return "Nhanh"
        case .medium: return "Vừa"
        case .deep: return "Tập trung sâu"
        }
    }

    var iconName: String {
        switch self {
        case .quick: return "bolt.fill"
        case .medium: return "battery.75percent"
        case .deep: return "brain.head.profile"
        }
    }

    var color: Color {
        switch self {
        case .quick: return .green
        case .medium: return .blue
        case .deep: return .purple
        }
    }
}

enum ContextCategory: String, Codable, CaseIterable, Identifiable {
    case work
    case personal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .work: return "Công việc"
        case .personal: return "Cá nhân"
        }
    }

    var iconName: String {
        switch self {
        case .work: return "briefcase.fill"
        case .personal: return "house.fill"
        }
    }
}

enum ContextTrigger: String, Codable, CaseIterable, Identifiable {
    case none
    case airpodsConnected
    case arrivingHome

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "Nhắc theo giờ"
        case .airpodsConnected: return "Khi đeo tai nghe AirPods"
        case .arrivingHome: return "Khi về đến nhà"
        }
    }

    var shortLabel: String? {
        switch self {
        case .none: return nil
        case .airpodsConnected: return "Đeo tai nghe"
        case .arrivingHome: return "Về đến nhà"
        }
    }

    var iconName: String {
        switch self {
        case .none: return "clock.fill"
        case .airpodsConnected: return "airpodspro"
        case .arrivingHome: return "location.fill"
        }
    }
}

struct TaskSubstep: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var estimatedMinutes: Int
    var isDone: Bool

    init(id: UUID = UUID(), title: String, estimatedMinutes: Int = 5, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.estimatedMinutes = estimatedMinutes
        self.isDone = isDone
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
    var energyLevel: EnergyLevel
    var estimatedMinutes: Int
    var contextCategory: ContextCategory
    var contextTrigger: ContextTrigger
    var substeps: [TaskSubstep]
    var snoozeCount: Int
    var isSomeday: Bool
    var isMilestone: Bool
    var attachedURL: String?
    var accountabilityBuddyName: String?
    var linkedPlanID: UUID?
    var linkedPlanStepID: UUID?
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
        energyLevel: EnergyLevel = .medium,
        estimatedMinutes: Int = 15,
        contextCategory: ContextCategory = .work,
        contextTrigger: ContextTrigger = .none,
        substeps: [TaskSubstep] = [],
        snoozeCount: Int = 0,
        isSomeday: Bool = false,
        isMilestone: Bool = false,
        attachedURL: String? = nil,
        accountabilityBuddyName: String? = nil,
        linkedPlanID: UUID? = nil,
        linkedPlanStepID: UUID? = nil,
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
        self.energyLevel = energyLevel
        self.estimatedMinutes = estimatedMinutes
        self.contextCategory = contextCategory
        self.contextTrigger = contextTrigger
        self.substeps = substeps
        self.snoozeCount = snoozeCount
        self.isSomeday = isSomeday
        self.isMilestone = isMilestone
        self.attachedURL = attachedURL
        self.accountabilityBuddyName = accountabilityBuddyName
        self.linkedPlanID = linkedPlanID
        self.linkedPlanStepID = linkedPlanStepID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // Backwards-compatible decoding for existing tasks.json files
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        dueDate = try c.decode(Date.self, forKey: .dueDate)
        isCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
        priority = try c.decodeIfPresent(TaskPriority.self, forKey: .priority) ?? .medium
        repeatRule = try c.decodeIfPresent(RepeatRule.self, forKey: .repeatRule) ?? .none
        advanceAlerts = try c.decodeIfPresent([AdvanceReminder].self, forKey: .advanceAlerts) ?? [.fifteenMinutes]
        alarmSound = try c.decodeIfPresent(AlarmSoundOption.self, forKey: .alarmSound) ?? .gentleChime
        isTimeSensitive = try c.decodeIfPresent(Bool.self, forKey: .isTimeSensitive) ?? false
        snoozeMinutes = try c.decodeIfPresent(Int.self, forKey: .snoozeMinutes) ?? 10
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        energyLevel = try c.decodeIfPresent(EnergyLevel.self, forKey: .energyLevel) ?? .medium
        estimatedMinutes = try c.decodeIfPresent(Int.self, forKey: .estimatedMinutes) ?? 15
        contextCategory = try c.decodeIfPresent(ContextCategory.self, forKey: .contextCategory) ?? .work
        contextTrigger = try c.decodeIfPresent(ContextTrigger.self, forKey: .contextTrigger) ?? .none
        substeps = try c.decodeIfPresent([TaskSubstep].self, forKey: .substeps) ?? []
        snoozeCount = try c.decodeIfPresent(Int.self, forKey: .snoozeCount) ?? 0
        isSomeday = try c.decodeIfPresent(Bool.self, forKey: .isSomeday) ?? false
        isMilestone = try c.decodeIfPresent(Bool.self, forKey: .isMilestone) ?? false
        attachedURL = try c.decodeIfPresent(String.self, forKey: .attachedURL)
        accountabilityBuddyName = try c.decodeIfPresent(String.self, forKey: .accountabilityBuddyName)
        linkedPlanID = try c.decodeIfPresent(UUID.self, forKey: .linkedPlanID)
        linkedPlanStepID = try c.decodeIfPresent(UUID.self, forKey: .linkedPlanStepID)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    var isOverdue: Bool {
        !isCompleted && !isSomeday && dueDate < Date()
    }

    var isDueToday: Bool {
        Calendar.current.isDateInToday(dueDate)
    }

    var substepProgress: Double {
        guard !substeps.isEmpty else { return isCompleted ? 1.0 : 0.0 }
        let done = substeps.filter(\.isDone).count
        return Double(done) / Double(substeps.count)
    }

    var daysUntilDue: Int {
        let cal = Calendar.current
        let startNow = cal.startOfDay(for: Date())
        let startDue = cal.startOfDay(for: dueDate)
        return cal.dateComponents([.day], from: startNow, to: startDue).day ?? 0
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
