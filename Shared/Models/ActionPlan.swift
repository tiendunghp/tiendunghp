import Foundation
import SwiftUI

enum PlanHealthStatus: String, Codable, Equatable {
    case onTrack
    case slightlyBehind
    case atRisk

    var title: String {
        switch self {
        case .onTrack: return "Đúng tiến độ"
        case .slightlyBehind: return "Hơi chậm"
        case .atRisk: return "Nguy cơ trễ"
        }
    }

    var badgeEmoji: String {
        switch self {
        case .onTrack: return "🟢"
        case .slightlyBehind: return "🟡"
        case .atRisk: return "🔴"
        }
    }

    var color: Color {
        switch self {
        case .onTrack: return .green
        case .slightlyBehind: return .orange
        case .atRisk: return .red
        }
    }

    var advice: String {
        switch self {
        case .onTrack:
            return "Đang bám sát lịch — giữ vững nhịp độ hiện tại!"
        case .slightlyBehind:
            return "Cần tăng thêm ~15 phút/ngày hoặc dời hạn chót thêm 2 ngày."
        case .atRisk:
            return "Nên cắt bớt việc phụ hoặc bấm \"Sắp xếp lại\" để tái lập lộ trình."
        }
    }
}

struct PlanStep: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var estimatedMinutes: Int
    var scheduledDate: Date
    var isCompleted: Bool
    var completedAt: Date?
    /// Blocker / Dependency: this step cannot be started until `dependsOnStepID` is completed.
    var dependsOnStepID: UUID?
    var isOptional: Bool

    init(
        id: UUID = UUID(),
        title: String,
        estimatedMinutes: Int = 15,
        scheduledDate: Date = Date(),
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        dependsOnStepID: UUID? = nil,
        isOptional: Bool = false
    ) {
        self.id = id
        self.title = title
        self.estimatedMinutes = estimatedMinutes
        self.scheduledDate = scheduledDate
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.dependsOnStepID = dependsOnStepID
        self.isOptional = isOptional
    }

    var isOverdue: Bool {
        !isCompleted && scheduledDate < Calendar.current.startOfDay(for: Date())
    }
}

struct PlanStage: Identifiable, Codable, Equatable {
    var id: UUID
    var orderIndex: Int
    var title: String
    var subtitle: String
    var steps: [PlanStep]

    init(
        id: UUID = UUID(),
        orderIndex: Int,
        title: String,
        subtitle: String = "",
        steps: [PlanStep] = []
    ) {
        self.id = id
        self.orderIndex = orderIndex
        self.title = title
        self.subtitle = subtitle
        self.steps = steps
    }

    var completedCount: Int {
        steps.filter(\.isCompleted).count
    }

    var isCompleted: Bool {
        !steps.isEmpty && steps.allSatisfy(\.isCompleted)
    }

    var progress: Double {
        guard !steps.isEmpty else { return 0 }
        return Double(completedCount) / Double(steps.count)
    }
}

struct ActionPlan: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var emoji: String
    /// "Vì sao bắt đầu?" motivation anchor pinned at the top of the plan.
    var anchorNote: String
    /// Optional inspiring photo filename saved inside App Group storage.
    var anchorImageFilename: String?
    var createdAt: Date
    var targetEndDate: Date
    var dailyNormalMinutes: Int
    /// Minimum Viable Day backup commitment for super-busy days (e.g., 5 minutes).
    var minimumViableMinutes: Int
    var minimumViableActivity: String
    /// ISO day keys ("yyyy-MM-dd") where the user logged a Minimum Viable Day win.
    var minimumViableDaysLogged: [String]
    /// Automatically feeds 1–2 smallest unblocked steps into the Today list.
    var autoFeedEnabled: Bool
    var isPriority: Bool
    var stages: [PlanStage]

    init(
        id: UUID = UUID(),
        title: String,
        emoji: String = "🎯",
        anchorNote: String = "",
        anchorImageFilename: String? = nil,
        createdAt: Date = Date(),
        targetEndDate: Date = Date().addingTimeInterval(28 * 86400),
        dailyNormalMinutes: Int = 30,
        minimumViableMinutes: Int = 5,
        minimumViableActivity: String = "Làm 5 phút khởi động để giữ mạch thực hiện",
        minimumViableDaysLogged: [String] = [],
        autoFeedEnabled: Bool = true,
        isPriority: Bool = false,
        stages: [PlanStage] = []
    ) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.anchorNote = anchorNote
        self.anchorImageFilename = anchorImageFilename
        self.createdAt = createdAt
        self.targetEndDate = targetEndDate
        self.dailyNormalMinutes = dailyNormalMinutes
        self.minimumViableMinutes = minimumViableMinutes
        self.minimumViableActivity = minimumViableActivity
        self.minimumViableDaysLogged = minimumViableDaysLogged
        self.autoFeedEnabled = autoFeedEnabled
        self.isPriority = isPriority
        self.stages = stages
    }

    // MARK: - Progress & Stage Gating (Milestones & Sprints)

    var allSteps: [PlanStep] {
        stages.flatMap(\.steps)
    }

    var totalStepsCount: Int {
        allSteps.count
    }

    var completedStepsCount: Int {
        allSteps.filter(\.isCompleted).count
    }

    var progress: Double {
        guard totalStepsCount > 0 else { return 0 }
        return Double(completedStepsCount) / Double(totalStepsCount)
    }

    var isFullyCompleted: Bool {
        totalStepsCount > 0 && completedStepsCount == totalStepsCount
    }

    /// Only the first incomplete stage is unlocked so the user never feels overwhelmed by 50 tasks at once.
    var activeStageIndex: Int {
        if let idx = stages.firstIndex(where: { !$0.isCompleted }) {
            return idx
        }
        return max(0, stages.count - 1)
    }

    var activeStage: PlanStage? {
        guard stages.indices.contains(activeStageIndex) else { return nil }
        return stages[activeStageIndex]
    }

    func isStageUnlocked(_ index: Int) -> Bool {
        index <= activeStageIndex
    }

    // MARK: - Blocker / Dependency Resolution

    func isStepBlocked(_ step: PlanStep) -> Bool {
        guard let depID = step.dependsOnStepID else { return false }
        guard let prerequisite = allSteps.first(where: { $0.id == depID }) else { return false }
        return !prerequisite.isCompleted
    }

    func blockerStepTitle(for step: PlanStep) -> String? {
        guard let depID = step.dependsOnStepID,
              let prerequisite = allSteps.first(where: { $0.id == depID }),
              !prerequisite.isCompleted else {
            return nil
        }
        return prerequisite.title
    }

    /// Picks the 1–2 smallest unblocked steps in the currently unlocked stage for Auto-Feed into Today.
    func nextActionableSteps(limit: Int = 2) -> [PlanStep] {
        guard let stage = activeStage else { return [] }
        let candidates = stage.steps
            .filter { !$0.isCompleted && !isStepBlocked($0) }
            .sorted { lhs, rhs in
                if lhs.estimatedMinutes != rhs.estimatedMinutes {
                    return lhs.estimatedMinutes < rhs.estimatedMinutes
                }
                return lhs.scheduledDate < rhs.scheduledDate
            }
        return Array(candidates.prefix(limit))
    }

    // MARK: - Plan Health & Dynamic ETA Forecast

    func overdueStepsCount(referenceDate: Date = Date()) -> Int {
        let startOfToday = Calendar.current.startOfDay(for: referenceDate)
        return allSteps.filter { !$0.isCompleted && $0.scheduledDate < startOfToday }.count
    }

    func daysRemaining(from referenceDate: Date = Date()) -> Int {
        let cal = Calendar.current
        let d1 = cal.startOfDay(for: referenceDate)
        let d2 = cal.startOfDay(for: targetEndDate)
        return cal.dateComponents([.day], from: d1, to: d2).day ?? 0
    }

    func planHealth(referenceDate: Date = Date()) -> PlanHealthStatus {
        if isFullyCompleted { return .onTrack }
        let overdue = overdueStepsCount(referenceDate: referenceDate)
        let totalDuration = max(86400, targetEndDate.timeIntervalSince(createdAt))
        let elapsed = max(0, referenceDate.timeIntervalSince(createdAt))
        let expectedProgress = min(1.0, elapsed / totalDuration)
        let lag = expectedProgress - progress

        if overdue >= 3 || lag >= 0.28 || (daysRemaining(from: referenceDate) < 0 && !isFullyCompleted) {
            return .atRisk
        }
        if overdue >= 1 || lag >= 0.12 {
            return .slightlyBehind
        }
        return .onTrack
    }

    /// Dynamic ETA forecasting realistic finish date based on actual completion pace & overdue lag.
    func projectedCompletionDate(referenceDate: Date = Date()) -> Date {
        if isFullyCompleted { return referenceDate }
        let remaining = max(1, totalStepsCount - completedStepsCount)
        let elapsedDays = max(1.0, referenceDate.timeIntervalSince(createdAt) / 86400.0)
        let overdue = overdueStepsCount(referenceDate: referenceDate)

        if completedStepsCount >= 2 {
            let stepsPerDay = Double(completedStepsCount) / elapsedDays
            let estimatedDaysNeeded = min(365.0, ceil(Double(remaining) / max(0.15, stepsPerDay)))
            let paceDate = referenceDate.addingTimeInterval(estimatedDaysNeeded * 86400.0)
            return max(paceDate, targetEndDate.addingTimeInterval(Double(overdue) * 86400.0))
        }

        if overdue > 0 {
            let slipDays = max(2, overdue * 2)
            return Calendar.current.date(byAdding: .day, value: slipDays, to: targetEndDate) ?? targetEndDate
        }
        return targetEndDate
    }

    func projectedCompletionSummary(referenceDate: Date = Date()) -> String {
        if isFullyCompleted {
            return "Xuất sắc! Bạn đã hoàn thành toàn bộ kế hoạch này."
        }
        let eta = projectedCompletionDate(referenceDate: referenceDate)
        let cal = Calendar.current
        let diffDays = cal.dateComponents([.day], from: cal.startOfDay(for: targetEndDate), to: cal.startOfDay(for: eta)).day ?? 0
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "dd/MM/yyyy"
        let etaStr = f.string(from: eta)

        if diffDays >= 2 {
            return "Với tốc độ hiện tại, dự kiến hoàn thành vào ngày \(etaStr) (chậm hơn mục tiêu \(diffDays) ngày)."
        }
        return "Với tốc độ hiện tại, bạn sẽ cán đích đúng hạn quanh ngày \(etaStr)."
    }

    // MARK: - Recovery Actions: Smart Reschedule & Minimum Viable Day

    /// Evenly redistributes all overdue and remaining steps across upcoming days without changing dependency order.
    @discardableResult
    mutating func smartReschedule(from now: Date = Date(), calendar: Calendar = .current) -> Int {
        let startToday = calendar.startOfDay(for: now)
        var incompleteRefs: [(Int, Int)] = []
        for sIdx in stages.indices {
            for stIdx in stages[sIdx].steps.indices {
                if !stages[sIdx].steps[stIdx].isCompleted {
                    incompleteRefs.append((sIdx, stIdx))
                }
            }
        }
        guard !incompleteRefs.isEmpty else { return 0 }

        let targetDays = max(incompleteRefs.count, max(7, daysRemaining(from: now)))
        let spanDays = max(targetDays, incompleteRefs.count)

        for (offsetIndex, ref) in incompleteRefs.enumerated() {
            let dayOffset = Int(Double(offsetIndex) * Double(spanDays) / Double(max(1, incompleteRefs.count)))
            let baseDay = calendar.date(byAdding: .day, value: dayOffset, to: startToday) ?? now
            let scheduled = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: baseDay) ?? baseDay
            stages[ref.0].steps[ref.1].scheduledDate = scheduled
        }

        if let lastRef = incompleteRefs.last {
            let lastStepDate = stages[lastRef.0].steps[lastRef.1].scheduledDate
            if lastStepDate > targetEndDate {
                targetEndDate = lastStepDate
            }
        }
        return incompleteRefs.count
    }

    static func dayKey(for date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    func hasLoggedMinimumViableDay(on date: Date = Date()) -> Bool {
        minimumViableDaysLogged.contains(Self.dayKey(for: date))
    }

    @discardableResult
    mutating func logMinimumViableDay(on date: Date = Date()) -> Bool {
        let key = Self.dayKey(for: date)
        guard !minimumViableDaysLogged.contains(key) else { return false }
        minimumViableDaysLogged.append(key)
        return true
    }

    // MARK: - Curated Initial Sample Plans

    static func samplePlans(now: Date = Date()) -> [ActionPlan] {
        let cal = Calendar.current
        let day: (Int) -> Date = { offset in
            let d = cal.date(byAdding: .day, value: offset, to: now) ?? now
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: d) ?? d
        }

        // Plan 1: Running 5km in 6 weeks (Priority plan with active Stage 2 & Minimum Viable Day)
        let runPlan = ActionPlan(
            title: "Chạy bộ 5km trong 6 tuần",
            emoji: "🏃‍♂️",
            anchorNote: "Khỏe mạnh hơn mỗi sáng để luôn tràn đầy năng lượng cho công việc và gia đình.",
            createdAt: day(-8),
            targetEndDate: day(34),
            dailyNormalMinutes: 30,
            minimumViableMinutes: 5,
            minimumViableActivity: "Giãn cơ & đi bộ nhanh 5 phút quanh nhà",
            autoFeedEnabled: true,
            isPriority: true,
            stages: [
                PlanStage(
                    orderIndex: 0,
                    title: "Chặng 1 • Tuần 1: Làm quen nhịp thở",
                    subtitle: "Tạo thói quen xỏ giày ra khỏi nhà",
                    steps: [
                        PlanStep(title: "Chuẩn bị giày chạy và chọn cung đường gần nhà", estimatedMinutes: 10, scheduledDate: day(-7), isCompleted: true, completedAt: day(-7)),
                        PlanStep(title: "Đi bộ nhanh 15p xen kẽ chạy nhẹ 5p", estimatedMinutes: 20, scheduledDate: day(-5), isCompleted: true, completedAt: day(-5)),
                        PlanStep(title: "Chạy chậm 1.5km giữ nhịp thở đều", estimatedMinutes: 20, scheduledDate: day(-3), isCompleted: true, completedAt: day(-3))
                    ]
                ),
                PlanStage(
                    orderIndex: 1,
                    title: "Chặng 2 • Tuần 2–3: Tăng sức bền 3km",
                    subtitle: "Đang mở khóa — tập trung từng buổi nhỏ",
                    steps: [
                        PlanStep(title: "Khởi động kỹ & chạy liên tục 2km", estimatedMinutes: 20, scheduledDate: day(-1), isCompleted: false),
                        PlanStep(title: "Tập bổ trợ cơ chân & plank 10 phút", estimatedMinutes: 10, scheduledDate: day(0), isCompleted: false),
                        PlanStep(title: "Chạy thử mốc 3km cuối tuần", estimatedMinutes: 25, scheduledDate: day(3), isCompleted: false)
                    ]
                ),
                PlanStage(
                    orderIndex: 2,
                    title: "Chặng 3 • Tuần 4–5: Chạm ngưỡng 4km",
                    subtitle: "Mở khóa sau khi xong 100% Chặng 2",
                    steps: [
                        PlanStep(title: "Chạy chậm phục hồi 3km nhẹ nhàng", estimatedMinutes: 25, scheduledDate: day(10), isCompleted: false),
                        PlanStep(title: "Chạy bền 4km không dừng nghỉ", estimatedMinutes: 30, scheduledDate: day(15), isCompleted: false)
                    ]
                ),
                PlanStage(
                    orderIndex: 3,
                    title: "Chặng 4 • Tuần 6: Về đích 5km trọn vẹn",
                    subtitle: "Cán mốc mục tiêu 5km",
                    steps: [
                        PlanStep(title: "Chạy nhẹ giữ sức trước ngày về đích", estimatedMinutes: 15, scheduledDate: day(26), isCompleted: false),
                        PlanStep(title: "Chinh phục mốc 5km & ăn mừng chiến thắng!", estimatedMinutes: 35, scheduledDate: day(32), isCompleted: false)
                    ]
                )
            ]
        )

        // Plan 2: Family Trip showcasing Blocker / Dependency ("Đặt vé máy bay" -> "Đặt phòng khách sạn")
        let flightStepID = UUID()
        let hotelStepID = UUID()
        let tripPlan = ActionPlan(
            title: "Du lịch Đà Lạt cùng gia đình",
            emoji: "✈️",
            anchorNote: "Tạo kỷ niệm đáng nhớ, nghỉ ngơi trọn vẹn bên những người thân yêu.",
            createdAt: day(-2),
            targetEndDate: day(18),
            dailyNormalMinutes: 20,
            minimumViableMinutes: 5,
            minimumViableActivity: "Lưu 1 quán ăn hoặc địa điểm đẹp vào ghi chú",
            autoFeedEnabled: false,
            isPriority: false,
            stages: [
                PlanStage(
                    orderIndex: 0,
                    title: "Chặng 1 • Chốt lịch & Đặt vé",
                    subtitle: "Có Nút thắt phụ thuộc để tránh đặt sai thứ tự",
                    steps: [
                        PlanStep(id: flightStepID, title: "Đặt vé máy bay khứ hồi", estimatedMinutes: 15, scheduledDate: day(0), isCompleted: false),
                        PlanStep(id: hotelStepID, title: "Đặt phòng khách sạn gần trung tâm", estimatedMinutes: 20, scheduledDate: day(1), isCompleted: false, dependsOnStepID: flightStepID),
                        PlanStep(title: "Thuê xe máy / xe đưa đón sân bay", estimatedMinutes: 10, scheduledDate: day(2), isCompleted: false, dependsOnStepID: hotelStepID)
                    ]
                ),
                PlanStage(
                    orderIndex: 1,
                    title: "Chặng 2 • Lịch trình ăn chơi & Chuẩn bị đồ",
                    subtitle: "Mở khóa khi hoàn tất đặt vé & phòng",
                    steps: [
                        PlanStep(title: "Lên danh sách quán ngon & điểm check-in", estimatedMinutes: 20, scheduledDate: day(8), isCompleted: false),
                        PlanStep(title: "Chuẩn bị áo ấm, sạc dự phòng & giấy tờ", estimatedMinutes: 15, scheduledDate: day(15), isCompleted: false)
                    ]
                )
            ]
        )

        return [runPlan, tripPlan]
    }
}
