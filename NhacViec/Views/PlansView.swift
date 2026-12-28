import SwiftUI
import PhotosUI
import UIKit

struct PlansView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedPlanID: UUID? = nil
    @State private var isShowingCreatePlanSheet: Bool = false
    @State private var createSheetInitialMode: PlanCreateMode = .aiPrompt
    @State private var quickAISentence: String = ""
    @State private var isEditingAnchorAlert: Bool = false
    @State private var anchorDraft: String = ""
    @State private var selectedAnchorPhotoItem: PhotosPickerItem? = nil

    // Quick add step into active stage (with optional Blocker / Dependency)
    @State private var isShowingAddStepSheet: Bool = false
    @State private var newStepTitle: String = ""
    @State private var newStepMinutes: Int = 15
    @State private var newStepDependencyID: UUID? = nil

    private var theme: ThemeConfiguration { viewModel.preferences.theme }
    private var accent: Color { theme.preset.accentColor }
    private var lightHeader: Bool { theme.usesLightHeaderText(for: colorScheme) }

    private var selectedPlan: ActionPlan? {
        if let id = selectedPlanID, let found = viewModel.plans.first(where: { $0.id == id }) {
            return found
        }
        return viewModel.priorityPlan
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackgroundView(config: theme, customImage: viewModel.customBackgroundImage)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // 1. Tạo kế hoạch đầy đủ trực diện (không cần vuốt ngang)
                        createPlanPanelCard

                        // 2. Danh sách ĐẦY ĐỦ tất cả kế hoạch theo chiều dọc (không sót kế hoạch)
                        allPlansVerticalSection

                        if let plan = selectedPlan {
                            // Tiêu đề chi tiết kế hoạch đang chọn
                            HStack(spacing: 6) {
                                Image(systemName: "scope")
                                    .foregroundStyle(lightHeader ? .white : accent)
                                Text("Chi tiết: \(plan.emoji) \(plan.title)")
                                    .font(.headline)
                                    .foregroundStyle(lightHeader ? .white : .primary)
                                    .lineLimit(1)
                            }
                            .padding(.top, 4)

                            // 3. Anchor Note ("Vì sao bắt đầu?") + Optional Inspiration Photo
                            anchorNoteCard(plan)

                            // 4. Plan Health (🟢/🟡/🔴) + Progress + Dynamic ETA + Recovery Rescue Bar
                            healthAndForecastCard(plan)

                            // 5. Auto-Feed Controls ("Bơm việc vào Hôm nay")
                            autoFeedStripCard(plan)

                            // 6. Visual Stage Timeline Strip ("Chuỗi chặng")
                            stageTimelineStripCard(plan)

                            // 7. Action Track: Active Unlocked Stage + Locked Future Stages
                            stagesActionTrackSection(plan)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Kế hoạch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        createSheetInitialMode = .aiPrompt
                        isShowingCreatePlanSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                            Text("Tạo kế hoạch")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(accent, in: Capsule())
                    }
                }
            }
            .sheet(isPresented: $isShowingCreatePlanSheet) {
                CreatePlanSheet(initialMode: createSheetInitialMode) { createdPlan in
                    viewModel.upsertPlan(createdPlan)
                    selectedPlanID = createdPlan.id
                }
                .environmentObject(viewModel)
                .environment(\.locale, Locale(identifier: "vi_VN"))
                .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
            }
            .sheet(isPresented: $isShowingAddStepSheet) {
                if let plan = selectedPlan {
                    addStepSheet(for: plan)
                        .environment(\.locale, Locale(identifier: "vi_VN"))
                        .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
                }
            }
            .alert("Ghi chú \"Vì sao bắt đầu?\"", isPresented: $isEditingAnchorAlert) {
                TextField("Lý do giữ lửa khi bạn dễ nản...", text: $anchorDraft)
                Button("Hủy", role: .cancel) {}
                Button("Lưu") {
                    if let plan = selectedPlan {
                        viewModel.updatePlanAnchorNote(planID: plan.id, note: anchorDraft)
                    }
                }
            }
            .onChange(of: selectedAnchorPhotoItem) { _, newItem in
                guard let newItem, let plan = selectedPlan else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        viewModel.savePlanAnchorPhoto(planID: plan.id, data: data)
                    }
                }
            }
            .onAppear {
                if selectedPlanID == nil {
                    selectedPlanID = viewModel.priorityPlan?.id
                }
            }
        }
    }

    // MARK: - Inline Create Plan Panel (Full Vertical, No Horizontal Swipe)

    private var createPlanPanelCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label("Tạo Kế Hoạch Mới", systemImage: "sparkles")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(accent)
                Spacer()
                Text("AI & Kho mẫu")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                TextField("VD: Chạy bộ 5km trong 6 tuần, ôn IELTS...", text: $quickAISentence)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    let trimmed = quickAISentence.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    let generated = VietnameseAIPlanGenerator.generate(from: trimmed)
                    viewModel.upsertPlan(generated)
                    selectedPlanID = generated.id
                    quickAISentence = ""
                } label: {
                    Text("Tạo AI")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            quickAISentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? accent.opacity(0.35) : accent,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .foregroundStyle(.white)
                }
                .disabled(quickAISentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Button {
                    createSheetInitialMode = .aiPrompt
                    isShowingCreatePlanSheet = true
                } label: {
                    Label("Trợ lý AI chi tiết", systemImage: "wand.and.stars")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .foregroundStyle(accent)
                }
                .buttonStyle(.plain)

                Button {
                    createSheetInitialMode = .blueprints
                    isShowingCreatePlanSheet = true
                } label: {
                    Label("Kho 5 Mẫu có sẵn", systemImage: "square.grid.2x2.fill")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .foregroundStyle(.teal)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .themedCard(theme)
    }

    // MARK: - All Plans Full Vertical List (No Horizontal Swipe)

    private var allPlansVerticalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Tất cả kế hoạch (\(viewModel.plans.count))")
                    .font(.headline)
                    .foregroundStyle(lightHeader ? .white : .primary)
                Spacer()
                if !viewModel.plans.isEmpty {
                    Text("Chạm để xem chi tiết")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(lightHeader ? .white.opacity(0.82) : .secondary)
                }
            }

            if viewModel.plans.isEmpty {
                emptyPlansCard
            } else {
                VStack(spacing: 10) {
                    ForEach(viewModel.plans) { plan in
                        planOverviewRowCard(plan)
                    }
                }
            }
        }
    }

    private func planOverviewRowCard(_ plan: ActionPlan) -> some View {
        let isSelected = selectedPlan?.id == plan.id
        let health = plan.planHealth()
        let daysLeft = plan.daysRemaining()

        return Button {
            withAnimation(.snappy(duration: 0.2)) {
                selectedPlanID = plan.id
            }
            FeedbackService.shared.gentleTap()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Text(plan.emoji)
                        .font(.title2)
                        .frame(width: 38, height: 38)
                        .background(
                            (isSelected ? accent : Color.gray).opacity(0.14),
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(plan.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            if plan.isPriority {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }

                        HStack(spacing: 8) {
                            Text("\(health.badgeEmoji) \(health.title)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(health.color)
                            Text("•")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text("Chặng \(min(plan.activeStageIndex + 1, max(1, plan.stages.count)))/\(max(1, plan.stages.count))")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text("•")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(daysLeft >= 0 ? "Còn \(daysLeft) ngày" : "Trễ \(abs(daysLeft)) ngày")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(daysLeft < 0 ? .red : .secondary)
                        }
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(Int(plan.progress * 100))%")
                            .font(.subheadline.weight(.heavy).monospacedDigit())
                            .foregroundStyle(isSelected ? accent : .primary)

                        if isSelected {
                            Text("Đang xem")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(accent, in: Capsule())
                                .foregroundStyle(.white)
                        }
                    }
                }

                ProgressView(value: plan.progress)
                    .tint(health.color)
            }
            .padding(13)
            .themedCard(
                theme,
                borderColor: isSelected ? accent : .clear,
                borderWidth: isSelected ? 1.8 : 0
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 1. Anchor Note ("Vì sao bắt đầu?")

    private func anchorNoteCard(_ plan: ActionPlan) -> some View {
        let anchorImage = viewModel.loadPlanAnchorImage(for: plan)
        let hasAnchorImage = anchorImage != nil
        let accentColor = accent

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Vì sao bắt đầu?", systemImage: "heart.text.square.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentColor)

                Spacer()

                PhotosPicker(selection: $selectedAnchorPhotoItem, matching: .images) {
                    Label(hasAnchorImage ? "Đổi ảnh" : "Ghim ảnh", systemImage: "photo.badge.plus")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(accentColor)
                }

                Menu {
                    Button("Sửa lý do bắt đầu") {
                        anchorDraft = plan.anchorNote
                        isEditingAnchorAlert = true
                    }
                    if !plan.isPriority {
                        Button("Đặt làm kế hoạch ưu tiên số 1") {
                            viewModel.setPriorityPlan(plan)
                        }
                    }
                    Button("Xóa kế hoạch này", role: .destructive) {
                        viewModel.deletePlan(plan)
                        selectedPlanID = viewModel.priorityPlan?.id
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let anchorImage {
                Image(uiImage: anchorImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 112)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            HStack(alignment: .top, spacing: 10) {
                Text(plan.emoji)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(plan.title)
                        .font(.headline)
                    Text(plan.anchorNote.isEmpty ? "Chạm để viết lý do truyền cảm hứng mỗi khi muốn bỏ cuộc." : "“\(plan.anchorNote)”")
                        .font(.caption)
                        .italic()
                        .foregroundStyle(.secondary)
                }
            }
            .onTapGesture {
                anchorDraft = plan.anchorNote
                isEditingAnchorAlert = true
            }
        }
        .padding(14)
        .themedCard(theme)
    }

    // MARK: - 2. Plan Health (🟢/🟡/🔴), Dynamic ETA & Recovery Mechanisms

    private func healthAndForecastCard(_ plan: ActionPlan) -> some View {
        let health = plan.planHealth()
        let overdue = plan.overdueStepsCount()
        let daysLeft = plan.daysRemaining()
        let mvdDoneToday = plan.hasLoggedMinimumViableDay()

        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                HStack(spacing: 5) {
                    Text(health.badgeEmoji)
                    Text("Sức khỏe: \(health.title)")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(health.color)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(health.color.opacity(0.14), in: Capsule())

                Spacer()

                Text(daysLeft >= 0 ? "Còn \(daysLeft) ngày" : "Quá hạn \(abs(daysLeft)) ngày")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(daysLeft < 0 ? .red : .secondary)
            }

            // Progress Bar
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Tiến độ tổng thể")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(plan.progress * 100))% (\(plan.completedStepsCount)/\(plan.totalStepsCount) bước)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(accent)
                }
                ProgressView(value: plan.progress)
                    .tint(health.color)
            }

            // Dynamic ETA Forecast + Advice
            VStack(alignment: .leading, spacing: 4) {
                Label(plan.projectedCompletionSummary(), systemImage: "chart.line.uptrend.xyaxis")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(health.advice)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(health.color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Recovery Bar: Smart Reschedule ("Sắp xếp lại") & Minimum Viable Day ("Ngày tối thiểu")
            HStack(spacing: 8) {
                Button {
                    viewModel.smartReschedulePlan(plan)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "wand.and.rays")
                        Text(overdue > 0 ? "Sắp xếp lại (\(overdue) trễ)" : "Sắp xếp lại lịch")
                    }
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        overdue > 0 ? Color.orange : accent.opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .foregroundStyle(overdue > 0 ? .white : accent)
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.logMinimumViableDay(for: plan)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: mvdDoneToday ? "checkmark.seal.fill" : "leaf.fill")
                        Text(mvdDoneToday ? "Đã giữ mạch \(plan.minimumViableMinutes)p" : "Ngày tối thiểu (\(plan.minimumViableMinutes)p)")
                    }
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        mvdDoneToday ? Color.green.opacity(0.18) : Color.teal.opacity(0.16),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .foregroundStyle(mvdDoneToday ? .green : .teal)
                }
                .buttonStyle(.plain)
            }

            Text("Ngày quá bận? Mức dự phòng chỉ \(plan.minimumViableMinutes)p (thay vì \(plan.dailyNormalMinutes)p): \(plan.minimumViableActivity)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .themedCard(theme)
    }

    // MARK: - 3. Auto-Feed Control ("Tự động bơm việc sang Hôm nay")

    private func autoFeedStripCard(_ plan: ActionPlan) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Label("Tự bơm 1–2 việc sang Hôm nay", systemImage: "arrow.triangle.branch")
                    .font(.caption.weight(.bold))
                Text(plan.autoFeedEnabled ? "Đang tự động trích bước nhỏ nhất vào danh sách Hôm nay" : "Đang tắt — chỉ xem trong tab Kế hoạch")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Bơm ngay") {
                if !plan.autoFeedEnabled {
                    viewModel.togglePlanAutoFeed(plan)
                } else {
                    viewModel.runAutoFeedNow()
                }
            }
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(accent.opacity(0.15), in: Capsule())
            .foregroundStyle(accent)
            .buttonStyle(.plain)

            Toggle("", isOn: Binding(
                get: { plan.autoFeedEnabled },
                set: { _ in viewModel.togglePlanAutoFeed(plan) }
            ))
            .labelsHidden()
            .tint(accent)
        }
        .padding(13)
        .themedCard(theme)
    }

    // MARK: - 4. Visual Stage Timeline Strip ("Chuỗi chặng")

    private func stageTimelineStripCard(_ plan: ActionPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Chuỗi chặng hành động", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("Chặng \(min(plan.activeStageIndex + 1, max(1, plan.stages.count)))/\(max(1, plan.stages.count))")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accent)
            }

            HStack(spacing: 0) {
                ForEach(Array(plan.stages.enumerated()), id: \.element.id) { idx, stage in
                    let isDone = stage.isCompleted
                    let isCurrent = !plan.isFullyCompleted && idx == plan.activeStageIndex
                    VStack(spacing: 5) {
                        ZStack {
                            if isCurrent {
                                Circle()
                                    .fill(accent.opacity(0.22))
                                    .frame(width: 30, height: 30)
                            }
                            Circle()
                                .fill(isDone ? Color.green : (isCurrent ? accent : Color.gray.opacity(0.28)))
                                .frame(width: 20, height: 20)
                            if isDone {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(.white)
                            } else if isCurrent {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 7, height: 7)
                            } else {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text("Chặng \(idx + 1)")
                            .font(.system(size: 10, weight: isCurrent ? .bold : .medium))
                            .foregroundStyle(isCurrent ? accent : .secondary)
                    }
                    if idx < plan.stages.count - 1 {
                        Rectangle()
                            .fill(isDone ? Color.green : Color.gray.opacity(0.25))
                            .frame(height: 3)
                            .frame(maxWidth: .infinity)
                            .padding(.bottom, 16)
                    }
                }
            }
        }
        .padding(14)
        .themedCard(theme)
    }

    // MARK: - 5. Action Track Stages (Unlocked Active Stage + Locked Future Stages)

    private func stagesActionTrackSection(_ plan: ActionPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Đường ray hành động")
                    .font(.headline)
                    .foregroundStyle(lightHeader ? .white : .primary)
                Spacer()
                Button {
                    newStepTitle = ""
                    newStepMinutes = 15
                    newStepDependencyID = nil
                    isShowingAddStepSheet = true
                } label: {
                    Label("Thêm bước", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(lightHeader ? .white : accent)
                }
                .buttonStyle(.plain)
            }

            ForEach(Array(plan.stages.enumerated()), id: \.element.id) { idx, stage in
                let isUnlocked = plan.isStageUnlocked(idx)
                let isCurrent = !plan.isFullyCompleted && idx == plan.activeStageIndex

                if isCurrent || stage.isCompleted {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    if stage.isCompleted {
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundStyle(.green)
                                    } else {
                                        Image(systemName: "flame.fill")
                                            .foregroundStyle(accent)
                                    }
                                    Text(stage.title)
                                        .font(.subheadline.weight(.bold))
                                }
                                if !stage.subtitle.isEmpty {
                                    Text(stage.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text("\(stage.completedCount)/\(stage.steps.count)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background((stage.isCompleted ? Color.green : accent).opacity(0.14), in: Capsule())
                                .foregroundStyle(stage.isCompleted ? .green : accent)
                        }

                        // Only expand steps for current active stage (completed stages show compact badge)
                        if isCurrent {
                            VStack(spacing: 8) {
                                ForEach(stage.steps) { step in
                                    planStepRow(plan: plan, step: step)
                                }
                            }
                        } else if stage.isCompleted {
                            Text("Đã hoàn thành 100% chặng này — tuyệt vời!")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(14)
                    .themedCard(theme, borderColor: isCurrent ? accent.opacity(0.45) : .clear, borderWidth: isCurrent ? 1.4 : 0)
                } else if !isUnlocked {
                    // Locked Future Stage — prevents overwhelm until previous stage reaches 100%
                    HStack(spacing: 12) {
                        Image(systemName: "lock.fill")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(width: 30, height: 30)
                            .background(Color.gray.opacity(0.16), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stage.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text("Mở khóa tự động sau khi hoàn thành 100% Chặng \(idx) (\(stage.steps.count) bước đang chờ)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(13)
                    .themedCard(theme)
                    .opacity(0.68)
                }
            }
        }
    }

    private func planStepRow(plan: ActionPlan, step: PlanStep) -> some View {
        let blockerTitle = plan.blockerStepTitle(for: step)
        let isBlocked = blockerTitle != nil

        return HStack(alignment: .top, spacing: 10) {
            Button {
                viewModel.togglePlanStep(planID: plan.id, stepID: step.id)
            } label: {
                Image(systemName: step.isCompleted ? "checkmark.circle.fill" : (isBlocked ? "lock.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(step.isCompleted ? .green : (isBlocked ? .gray : accent))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(step.isCompleted)
                    .foregroundStyle(step.isCompleted || isBlocked ? .secondary : .primary)

                HStack(spacing: 8) {
                    Label("\(step.estimatedMinutes)p", systemImage: "clock")
                    Label(step.scheduledDate.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                        .foregroundStyle(step.isOverdue ? .red : .secondary)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)

                if let blockerTitle {
                    Label("Nút thắt — Chờ xong: \(blockerTitle)", systemImage: "link")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                        .padding(.top, 1)
                }
            }

            Spacer(minLength: 4)

            if !step.isCompleted && !isBlocked {
                Button {
                    viewModel.startPlanFocusSession(plan: plan, step: step)
                } label: {
                    Label("Tập trung", systemImage: "platter.filled.top.iphone")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(accent.opacity(0.15), in: Capsule())
                        .foregroundStyle(accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(11)
        .background(Color(.tertiarySystemGroupedBackground).opacity(0.78), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .opacity(isBlocked ? 0.52 : 1.0)
    }

    private func addStepSheet(for plan: ActionPlan) -> some View {
        let activeSteps = plan.activeStage?.steps ?? []
        return NavigationStack {
            Form {
                Section("Bước mới vào chặng hiện tại") {
                    TextField("Tên bước cần thực hiện...", text: $newStepTitle)
                    Stepper("Thời lượng dự kiến: \(newStepMinutes) phút", value: $newStepMinutes, in: 5...120, step: 5)
                }
                Section("Nút thắt (Phụ thuộc thứ tự)") {
                    Picker("Phải hoàn thành trước", selection: $newStepDependencyID) {
                        Text("Không phụ thuộc").tag(UUID?.none)
                        ForEach(activeSteps) { st in
                            Text(st.title).tag(Optional(st.id))
                        }
                    }
                }
            }
            .navigationTitle("Thêm bước kế hoạch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { isShowingAddStepSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Thêm") {
                        var updated = plan
                        let stageIdx = updated.activeStageIndex
                        if updated.stages.indices.contains(stageIdx) {
                            let step = PlanStep(
                                title: newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                                estimatedMinutes: newStepMinutes,
                                scheduledDate: Date(),
                                dependsOnStepID: newStepDependencyID
                            )
                            updated.stages[stageIdx].steps.append(step)
                            viewModel.upsertPlan(updated)
                        }
                        isShowingAddStepSheet = false
                    }
                    .disabled(newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }

    private var emptyPlansCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 6) {
                Image(systemName: "map.fill")
                    .font(.title)
                    .foregroundStyle(accent)
                Text("Chưa có kế hoạch nào")
                    .font(.headline)
                Text("Nhập 1 câu mô tả ở khung trên hoặc chạm 1 mẫu kế hoạch bên dưới để khởi chạy ngay:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 8) {
                ForEach(PlanBlueprintsCatalog.all) { bp in
                    Button {
                        let plan = bp.builder(Date())
                        viewModel.upsertPlan(plan)
                        selectedPlanID = plan.id
                    } label: {
                        HStack(spacing: 10) {
                            Text(bp.emoji)
                                .font(.title3)
                                .frame(width: 34, height: 34)
                                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bp.title)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.primary)
                                Text("\(bp.durationWeeks) tuần • \(bp.summary)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(accent)
                        }
                        .padding(10)
                        .background(Color(.tertiarySystemGroupedBackground).opacity(0.82), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .themedCard(theme)
    }
}
