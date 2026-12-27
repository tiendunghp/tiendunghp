import SwiftUI
import WidgetKit
import AppIntents

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 17.0, *)
struct DeadlineLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DeadlineActivityAttributes.self) { context in
            // Lock Screen / Banner Live Activity
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: context.state.isTwoMinuteMode ? "bolt.circle.fill" : (context.state.isUrgent ? "flame.fill" : "alarm.fill"))
                            .foregroundStyle(context.state.isTwoMinuteMode ? .mint : (context.state.isUrgent ? .orange : .indigo))
                        Text(context.state.isTwoMinuteMode ? "LÀM THỬ 2 PHÚT" : context.attributes.categoryLabel.uppercased())
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(context.state.isTwoMinuteMode ? .mint : .secondary)
                    }

                    Text(context.state.taskTitle)
                        .font(.headline)
                        .lineLimit(1)

                    Text("Hôm nay: \(context.state.completedToday)/\(context.state.totalToday) việc xong")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Text(context.state.dueDate, style: .timer)
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(context.state.isUrgent ? .orange : .indigo)

                    Button(intent: ToggleTaskCompletionIntent(taskID: context.attributes.taskID)) {
                        Label("Xong", systemImage: "checkmark.circle.fill")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.green.opacity(0.2), in: Capsule())
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .activityBackgroundTint(Color(.systemBackground).opacity(0.95))
            .activitySystemActionForegroundColor(.indigo)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.categoryLabel, systemImage: "alarm.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.dueDate, style: .timer)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(.orange)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.taskTitle)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Button(intent: SnoozeTaskIntent(taskID: context.attributes.taskID, minutes: 10)) {
                            Label("Báo lại 10p", systemImage: "zzz")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.25), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button(intent: ToggleTaskCompletionIntent(taskID: context.attributes.taskID)) {
                            Label("Hoàn thành", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.green.opacity(0.25), in: Capsule())
                                .foregroundStyle(.green)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } compactLeading: {
                Image(systemName: "alarm.fill")
                    .foregroundStyle(.orange)
            } compactTrailing: {
                Text(context.state.dueDate, style: .timer)
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.orange)
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: "alarm.fill")
                    .foregroundStyle(.orange)
            }
            .keylineTint(.orange)
        }
    }
}
#endif
