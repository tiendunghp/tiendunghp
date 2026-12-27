import SwiftUI
import WidgetKit
import AppIntents

// MARK: - Shared Plan Timeline Entry & Provider

struct PlanWidgetEntry: TimelineEntry {
    let date: Date
    let plan: ActionPlan?
    let accentColor: Color
}

struct PlanWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlanWidgetEntry {
        PlanWidgetEntry(date: Date(), plan: ActionPlan.samplePlans().first, accentColor: .indigo)
    }

    func getSnapshot(in context: Context, completion: @escaping (PlanWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlanWidgetEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .minute, value: 20, to: Date()) ?? Date().addingTimeInterval(1200)
        completion(Timeline(entries: [loadEntry()], policy: .after(next)))
    }

    private func loadEntry() -> PlanWidgetEntry {
        AppGroupStore.shared.seedIfNeeded()
        let prefs = AppGroupStore.shared.loadPreferences()
        let plan = AppGroupStore.shared.priorityPlan()
        return PlanWidgetEntry(date: Date(), plan: plan, accentColor: prefs.theme.preset.accentColor)
    }
}

// MARK: - 1. Widget "Thanh tiến độ Kế hoạch" (Medium / Large)

struct PlanProgressWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PlanWidgetEntry

    var body: some View {
        if let plan = entry.plan {
            let health = plan.planHealth(referenceDate: entry.date)
            let daysLeft = plan.daysRemaining(from: entry.date)
            let nextStep = plan.nextActionableSteps(limit: 1).first

            VStack(alignment: .leading, spacing: family == .systemLarge ? 11 : 8) {
                HStack(spacing: 6) {
                    Text("\(plan.emoji) \(plan.title)")
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(health.badgeEmoji) \(health.title)")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(health.color.opacity(0.15), in: Capsule())
                        .foregroundStyle(health.color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Hoàn thành \(Int(plan.progress * 100))% (\(plan.completedStepsCount)/\(plan.totalStepsCount) bước)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(entry.accentColor)
                        Spacer()
                        Text(daysLeft >= 0 ? "Còn \(daysLeft) ngày" : "Quá hạn \(abs(daysLeft)) ngày")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(daysLeft < 0 ? .red : .secondary)
                    }
                    ProgressView(value: plan.progress)
                        .tint(health.color)
                }

                if family == .systemLarge {
                    if !plan.anchorNote.isEmpty {
                        Text("“\(plan.anchorNote)”")
                            .font(.caption2)
                            .italic()
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(entry.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    // Show next 2 actionable steps with direct interactive checkmarks
                    let steps = plan.nextActionableSteps(limit: 2)
                    if !steps.isEmpty {
                        VStack(spacing: 6) {
                            ForEach(steps) { st in
                                HStack(spacing: 8) {
                                    Button(intent: TogglePlanStepIntent(planID: plan.id.uuidString, stepID: st.id.uuidString)) {
                                        Image(systemName: "circle")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(entry.accentColor)
                                    }
                                    .buttonStyle(.plain)

                                    Text(st.title)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(st.estimatedMinutes)p")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            }
                        }
                    }
                }

                Spacer(minLength: 0)

                if let nextStep {
                    Link(destination: DeepLink.planFocus(planID: plan.id, stepID: nextStep.id).url) {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.caption2.weight(.bold))
                            Text("Bắt đầu ngay: \(nextStep.title)")
                                .font(.caption2.weight(.bold))
                                .lineLimit(1)
                            Spacer()
                            Text("\(nextStep.estimatedMinutes)p")
                                .font(.caption2.weight(.heavy))
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(entry.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                    }
                } else {
                    Link(destination: DeepLink.planTab.url) {
                        Label("Đã hoàn thành 100% kế hoạch!", systemImage: "checkmark.seal.fill")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Color.green.opacity(0.16), in: Capsule())
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(14)
            .containerBackground(for: .widget) { Color(.systemBackground) }
        } else {
            VStack(spacing: 6) {
                Image(systemName: "map.fill")
                    .font(.title2)
                    .foregroundStyle(entry.accentColor)
                Text("Chưa có kế hoạch ưu tiên")
                    .font(.caption.weight(.bold))
                Link(destination: DeepLink.planTab.url) {
                    Text("Tạo kế hoạch ngay")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(entry.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                }
            }
            .padding(14)
            .containerBackground(for: .widget) { Color(.systemBackground) }
        }
    }
}

struct PlanProgressWidget: Widget {
    let kind = "PlanProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PlanWidgetProvider()) { entry in
            PlanProgressWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Thanh tiến độ Kế hoạch")
        .description("Hiển thị kế hoạch ưu tiên, % hoàn thành, số ngày còn lại và nút bắt đầu bước tiếp theo ngay lập tức.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - 2. Widget "Chuỗi chặng" (Timeline Mini — Small / Medium)

struct PlanMilestonesTimelineWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PlanWidgetEntry

    var body: some View {
        if let plan = entry.plan {
            let stages = Array(plan.stages.prefix(5))
            let activeIdx = plan.activeStageIndex

            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 5) {
                    Text(plan.emoji)
                    Text(plan.title)
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(Int(plan.progress * 100))%")
                        .font(.caption2.weight(.heavy).monospacedDigit())
                        .foregroundStyle(entry.accentColor)
                }

                // Visual 4–5 Milestone Nodes along a horizontal progress track
                HStack(spacing: 0) {
                    ForEach(Array(stages.enumerated()), id: \.element.id) { idx, stage in
                        let isDone = stage.isCompleted
                        let isCurrent = !plan.isFullyCompleted && idx == activeIdx
                        ZStack {
                            if isCurrent {
                                Circle()
                                    .fill(entry.accentColor.opacity(0.24))
                                    .frame(width: family == .systemSmall ? 22 : 28, height: family == .systemSmall ? 22 : 28)
                            }
                            Circle()
                                .fill(isDone ? Color.green : (isCurrent ? entry.accentColor : Color.gray.opacity(0.25)))
                                .frame(width: family == .systemSmall ? 14 : 18, height: family == .systemSmall ? 14 : 18)
                            if isDone {
                                Image(systemName: "checkmark")
                                    .font(.system(size: family == .systemSmall ? 7 : 9, weight: .heavy))
                                    .foregroundStyle(.white)
                            } else if isCurrent {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: family == .systemSmall ? 5 : 6, height: family == .systemSmall ? 5 : 6)
                            }
                        }
                        if idx < stages.count - 1 {
                            Rectangle()
                                .fill(isDone ? Color.green : Color.gray.opacity(0.25))
                                .frame(height: 2.5)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.vertical, 2)

                if let activeStage = plan.activeStage {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plan.isFullyCompleted ? "🎉 Hoàn thành tất cả chặng!" : activeStage.title)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.primary)
                            .lineLimit(family == .systemSmall ? 2 : 1)
                        Text("Chặng \(min(activeIdx + 1, max(1, plan.stages.count)))/\(max(1, plan.stages.count)) • Xong \(activeStage.completedCount)/\(activeStage.steps.count) bước")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(13)
            .widgetURL(DeepLink.planTab.url)
            .containerBackground(for: .widget) { Color(.systemBackground) }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Label("Chuỗi chặng", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(entry.accentColor)
                Text("Tạo kế hoạch để theo dõi tiến trình từng chặng tại đây.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(13)
            .widgetURL(DeepLink.planTab.url)
            .containerBackground(for: .widget) { Color(.systemBackground) }
        }
    }
}

struct PlanMilestonesTimelineWidget: Widget {
    let kind = "PlanMilestonesTimelineWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PlanWidgetProvider()) { entry in
            PlanMilestonesTimelineWidgetView(entry: entry)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .configurationDisplayName("Chuỗi chặng Kế hoạch")
        .description("Hiển thị 4–5 dấu chấm thể hiện các chặng của kế hoạch — sáng màu khi xong và nổi bật chặng đang làm.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
