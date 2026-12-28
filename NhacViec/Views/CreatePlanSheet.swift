import SwiftUI

enum PlanCreateMode: String, CaseIterable, Identifiable {
    case aiPrompt = "Tạo từ 1 câu (AI)"
    case blueprints = "Kho Mẫu có sẵn"

    var id: String { rawValue }
}

struct CreatePlanSheet: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    let initialMode: PlanCreateMode
    let onCreate: (ActionPlan) -> Void

    @State private var mode: PlanCreateMode
    @State private var aiSentence: String = ""
    @State private var draftPlan: ActionPlan? = nil

    init(initialMode: PlanCreateMode = .aiPrompt, onCreate: @escaping (ActionPlan) -> Void) {
        self.initialMode = initialMode
        self.onCreate = onCreate
        _mode = State(initialValue: initialMode)
    }

    private var accent: Color { viewModel.preferences.theme.preset.accentColor }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Cách tạo kế hoạch", selection: $mode) {
                    ForEach(PlanCreateMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if mode == .aiPrompt {
                            aiPlannerSection
                        } else {
                            blueprintsSection
                        }

                        if let plan = draftPlan {
                            draftPreviewSection(plan)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
            }
            .padding(.top, 8)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Tạo Kế Hoạch Mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    // MARK: - 1-Sentence AI Planner

    private var aiPlannerSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label("Trợ lý dựng lộ trình từ 1 câu mô tả", systemImage: "sparkles")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(accent)

            Text("Chỉ cần viết mục tiêu và thời gian mong muốn — hệ thống sẽ tự chia chặng theo tuần, gắn Nút thắt phụ thuộc, lịch nhắc và Ngày tối thiểu.")
                .font(.caption)
                .foregroundStyle(.secondary)

            TextField("VD: Tôi muốn chạy bộ được 5km trong 6 tuần tới...", text: $aiSentence, axis: .vertical)
                .lineLimit(2...4)
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text("Gợi ý mẫu nhanh:")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                ForEach([
                    "Tôi muốn chạy bộ được 5km trong 6 tuần tới",
                    "Ôn thi tiếng Anh IELTS trong 8 tuần",
                    "Tiết kiệm 30 triệu trong 3 tháng",
                    "Chuyển nhà gọn gàng trong 3 tuần"
                ], id: \.self) { sample in
                    Button {
                        aiSentence = sample
                        draftPlan = VietnameseAIPlanGenerator.generate(from: sample)
                        FeedbackService.shared.gentleTap()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.caption2)
                                .foregroundStyle(accent)
                            Text(sample)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                draftPlan = VietnameseAIPlanGenerator.generate(from: aiSentence)
                FeedbackService.shared.gentleTap()
            } label: {
                Label("Dựng lộ trình từng tuần ngay", systemImage: "wand.and.stars")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .disabled(aiSentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(aiSentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground).opacity(0.5), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Curated Blueprints Gallery

    private var blueprintsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Kho Mẫu Kế Hoạch sẵn sàng chạy ngay", systemImage: "square.grid.2x2.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(accent)

            ForEach(PlanBlueprintsCatalog.all) { bp in
                Button {
                    draftPlan = bp.builder(Date())
                    FeedbackService.shared.gentleTap()
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Text(bp.emoji)
                            .font(.title)
                            .frame(width: 44, height: 44)
                            .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(bp.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(bp.durationWeeks) tuần")
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(accent.opacity(0.14), in: Capsule())
                                    .foregroundStyle(accent)
                            }
                            Text(bp.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                            Text("Ngày tối thiểu: \(bp.minimumViableMinutes)p • \(bp.category)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.teal)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Editable Draft Roadmap Preview & Launch

    private func draftPreviewSection(_ plan: ActionPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(plan.emoji) Xem trước lộ trình")
                    .font(.headline)
                Spacer()
                Text("\(plan.stages.count) chặng • \(plan.totalStepsCount) bước")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accent)
            }

            TextField("Tên kế hoạch", text: Binding(
                get: { draftPlan?.title ?? "" },
                set: { draftPlan?.title = $0 }
            ))
            .font(.subheadline.weight(.bold))
            .padding(10)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))

            TextField("Vì sao bắt đầu? (Ghi chú giữ động lực)", text: Binding(
                get: { draftPlan?.anchorNote ?? "" },
                set: { draftPlan?.anchorNote = $0 }
            ))
            .font(.caption)
            .padding(10)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))

            Toggle("Tự bơm 1–2 việc nhỏ nhất sang Hôm nay", isOn: Binding(
                get: { draftPlan?.autoFeedEnabled ?? true },
                set: { draftPlan?.autoFeedEnabled = $0 }
            ))
            .font(.caption.weight(.semibold))
            .tint(accent)

            ForEach(plan.stages) { stage in
                stagePreviewCard(stage)
            }

            Button {
                if let finalPlan = draftPlan {
                    onCreate(finalPlan)
                    dismiss()
                }
            } label: {
                Label("Khởi chạy kế hoạch & Bật nhắc nhở", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.green, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func stagePreviewCard(_ stage: PlanStage) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(stage.title)
                .font(.caption.weight(.bold))
                .foregroundStyle(accent)
            ForEach(stage.steps) { step in
                HStack(spacing: 6) {
                    Image(systemName: step.dependsOnStepID == nil ? "circle" : "link.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(step.dependsOnStepID == nil ? Color.secondary : Color.orange)
                    Text(step.title)
                        .font(.caption)
                    Spacer()
                    Text("\(step.estimatedMinutes)p")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}
