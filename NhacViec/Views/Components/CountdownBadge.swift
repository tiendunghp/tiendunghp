import SwiftUI

struct CountdownBadge: View {
    let dueDate: Date
    let isCompleted: Bool
    var compact: Bool = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let delta = dueDate.timeIntervalSince(now)
            let isOverdue = !isCompleted && delta < 0
            let isSoon = !isCompleted && delta >= 0 && delta <= 3600

            let text: String = {
                if isCompleted { return "Đã xong" }
                return Self.format(delta: delta)
            }()

            let tint: Color = {
                if isCompleted { return .green }
                if isOverdue { return .red }
                if isSoon { return .orange }
                return .indigo
            }()

            HStack(spacing: 4) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : (isOverdue ? "exclamationmark.triangle.fill" : "timer"))
                    .font(.caption2.weight(.semibold))
                Text(text)
                    .font(compact ? .caption2.weight(.semibold).monospacedDigit() : .caption.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
            }
            .foregroundStyle(tint)
            .padding(.horizontal, compact ? 7 : 9)
            .padding(.vertical, compact ? 3 : 4)
            .background(tint.opacity(0.14), in: Capsule())
        }
    }

    static func format(delta: TimeInterval) -> String {
        let absDelta = Int(abs(delta))
        let days = absDelta / 86_400
        let hours = (absDelta % 86_400) / 3_600
        let minutes = (absDelta % 3_600) / 60
        let seconds = absDelta % 60

        let value: String
        if days > 0 {
            value = "\(days)n \(hours)g"
        } else if hours > 0 {
            value = "\(hours)g \(minutes)p"
        } else if minutes > 0 {
            value = "\(minutes)p \(seconds)s"
        } else {
            value = "\(seconds)s"
        }
        return delta < 0 ? "Quá \(value)" : "Còn \(value)"
    }
}
