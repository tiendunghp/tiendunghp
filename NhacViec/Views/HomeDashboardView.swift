import SwiftUI

struct HomeDashboardView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared

    @State private var quickTitle: String = ""
    @State private var quickContent: String = ""
    @State private var quickColor: StickyNoteColor = .sunshine
    @State private var pinToWidget: Bool = true
    @State private var selectedPreset: QuickDeadlinePreset? = nil
    @State private var isCustomDateEnabled: Bool = false
    @State private var customDueDate: Date = Date().addingTimeInterval(3600)
    @State private var noteSearchText: String = ""
    @State private var showPinnedNotesOnly: Bool = false
    @FocusState private var isComposerFocused: Bool

    private var theme: ThemeConfiguration { viewModel.preferences.theme }
    private var accent: Color { theme.preset.accentColor }
    private var lightHeader: Bool { theme.usesLightHeaderText(for: colorScheme) }
    private let noteGridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var effectiveScheduledDate: Date? {
        if isCustomDateEnabled { return customDueDate }
        return selectedPreset?.targetDate()
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ThemedBackgroundView(config: theme, customImage: viewModel.customBackgroundImage)

                ScrollView {
                    VStack(spacing: theme.compactDensity ? 12 : 15) {
                        // Single-line header: Nhắc Việc cho Lê Tiến Dũng + "+ Tạo nhắc việc"
                        headerBar

                        // Unified 3-part switcher inside "Nhắc việc LTD" (Tổng quan | Công việc | Ghi chú)
                        Picker("Phân mục", selection: $viewModel.selectedHomeSection) {
                            ForEach(HomeSection.allCases) { sec in
                                Text(sec.rawValue).tag(sec)
                            }
                        }
                        .pickerStyle(.segmented)

                        // Quick Utility Strip: Kính & Chủ đề, Sáng/Tối, Quét hóa đơn, Tập trung, Đang mệt
                        quickToolsStrip

                        switch viewModel.selectedHomeSection {
                        case .overview:
                            overviewContent
                        case .calendarTasks:
                            calendarAndTasksContent
                        case .notes:
                            stickyNotesBoardContent
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 86)
                }

                // Floating Liquid Glass Voice Quick Reminder Button (thumb-friendly)
                Button {
                    viewModel.openInstantVoiceReminder()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "mic.fill")
                            .font(.subheadline.weight(.bold))
                        Text("Nói nhắc việc")
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: [Color.red, accent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(0.45), lineWidth: 1.2)
                    )
                    .shadow(color: accent.opacity(0.38), radius: 12, y: 5)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 16)
                .padding(.bottom, 14)
                .accessibilityLabel("Nút nhắc việc nhanh bằng giọng nói")
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Xong") { isComposerFocused = false }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Single-Line Header

    private var headerBar: some View {
        HStack(spacing: 8) {
            Text("Nhắc Việc cho Lê Tiến Dũng")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(lightHeader ? .white : .primary)
                .shadow(color: lightHeader ? .black.opacity(0.35) : .clear, radius: 3, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .layoutPriority(1)

            Spacer(minLength: 4)

            Button {
                viewModel.openNewTaskSheet()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                    Text("Tạo nhắc việc")
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(accent, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.3), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
    }

    // MARK: - Dedicated Instant Voice Quick Reminder Bar

    private var voiceQuickReminderBar: some View {
        Button {
            viewModel.openInstantVoiceReminder()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.red, Color.pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 38)
                        .shadow(color: Color.red.opacity(0.32), radius: 6, y: 2)
                    Image(systemName: "mic.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Nhắc việc nhanh bằng giọng nói & Nhập liệu tiếng Việt (LTD)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Text(viewModel.recentSuggestions.isEmpty ? "Chạm & nói tự nhiên → tự tách ngày giờ & lưu gợi ý" : "Đã lưu \(viewModel.recentSuggestions.count) gợi ý trước đó • chạm để nói/chọn ngay")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Image(systemName: "waveform")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(accent)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .themedCard(theme)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Quick Tools Strip (Theme & Glass, Light/Dark, OCR, Focus Mode, Tired Mode)

    private var quickToolsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    viewModel.isShowingThemeStudio = true
                } label: {
                    Label("\(theme.preset.iconEmoji) Kính & Chủ đề", systemImage: "paintpalette.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .liquidGlassPill(theme)
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)

                // 1-tap Light / Dark / System Theme Toggle
                Button {
                    viewModel.cycleAppearanceMode()
                } label: {
                    Label("Chế độ: \(theme.appearanceMode.title)", systemImage: theme.appearanceMode.iconName)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .liquidGlassPill(theme, isActive: theme.appearanceMode == .dark)
                        .foregroundStyle(theme.appearanceMode == .dark ? .white : .primary)
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.quickCaptureInitialMode = .ocrScan
                    viewModel.autoStartVoiceCapture = false
                    viewModel.isShowingQuickCaptureSheet = true
                } label: {
                    Label("Quét hóa đơn", systemImage: "doc.text.viewfinder")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .liquidGlassPill(theme)
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)

                // Focus Mode filter toggle
                Menu {
                    Button("Tất cả (Công việc & Cá nhân)") { viewModel.setActiveFocusCategory(nil) }
                    Button("Chế độ Làm việc") { viewModel.setActiveFocusCategory(.work) }
                    Button("Chế độ Cá nhân") { viewModel.setActiveFocusCategory(.personal) }
                } label: {
                    Label(
                        viewModel.preferences.activeFocusCategory?.title ?? "Tập trung: Tất cả",
                        systemImage: "moon.circle.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .liquidGlassPill(theme, isActive: viewModel.preferences.activeFocusCategory != nil)
                    .foregroundStyle(viewModel.preferences.activeFocusCategory != nil ? .white : .primary)
                }

                // Energy / Tired Mode toggle
                Button {
                    withAnimation(.snappy) {
                        viewModel.isTiredMode.toggle()
                    }
                    FeedbackService.shared.gentleTap()
                } label: {
                    Label(viewModel.isTiredMode ? "Đang mệt: Việc nhẹ" : "Đang mệt?", systemImage: "bolt.heart.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            viewModel.isTiredMode ? Color.green : Color.clear,
                            in: Capsule()
                        )
                        .liquidGlassPill(theme, isActive: false)
                        .foregroundStyle(viewModel.isTiredMode ? .white : .primary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Quick Note Composer Card

    private var quickNoteComposerCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label("Viết ghi chú nhanh", systemImage: "square.and.pencil")
                    .font(.headline)
                    .foregroundStyle(quickColor.inkColor)

                Spacer()

                Button {
                    pinToWidget.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: pinToWidget ? "pin.fill" : "pin.slash")
                        Text(pinToWidget ? "Ghim màn hình" : "Không ghim")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(pinToWidget ? quickColor.accentColor : quickColor.inkColor.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.68), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            TextField("Tiêu đề ngắn (tùy chọn)...", text: $quickTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(quickColor.inkColor)
                .focused($isComposerFocused)

            ZStack(alignment: .topLeading) {
                if quickContent.isEmpty {
                    Text("Gõ ngay ghi chú, ý tưởng hoặc việc cần nhớ...")
                        .font(.body)
                        .foregroundStyle(quickColor.inkColor.opacity(0.45))
                        .padding(.top, 8)
                        .padding(.leading, 4)
                }
                TextEditor(text: $quickContent)
                    .font(.body)
                    .foregroundStyle(quickColor.inkColor)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: theme.compactDensity ? 60 : 72, maxHeight: 120)
                    .focused($isComposerFocused)
            }
            .padding(8)
            .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Date & time picker button + 1-tap presets (no "Chỉ ghi chú")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            isCustomDateEnabled.toggle()
                            if isCustomDateEnabled {
                                selectedPreset = nil
                                if customDueDate < Date() {
                                    customDueDate = Date().addingTimeInterval(3600)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.caption2.weight(.bold))
                            Text(isCustomDateEnabled ? customDueDate.formatted(date: .numeric, time: .shortened) : "Chọn ngày giờ")
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            isCustomDateEnabled ? quickColor.accentColor : Color.white.opacity(0.75),
                            in: Capsule()
                        )
                        .foregroundStyle(isCustomDateEnabled ? Color.white : quickColor.inkColor)
                    }
                    .buttonStyle(.plain)

                    ForEach(QuickDeadlinePreset.allCases) { preset in
                        let isSelected = !isCustomDateEnabled && selectedPreset == preset
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                isCustomDateEnabled = false
                                selectedPreset = (selectedPreset == preset) ? nil : preset
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "bell.fill")
                                    .font(.caption2)
                                Text(preset.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                isSelected ? quickColor.accentColor : Color.white.opacity(0.68),
                                in: Capsule()
                            )
                            .foregroundStyle(isSelected ? Color.white : quickColor.inkColor)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if isCustomDateEnabled {
                HStack(spacing: 8) {
                    DatePicker(
                        "Hạn nhắc",
                        selection: $customDueDate,
                        in: Date()...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(quickColor.accentColor)

                    Spacer()

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            isCustomDateEnabled = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(quickColor.inkColor.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.68), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // Single composite color picker + Save
            HStack {
                StickyColorMenuButton(selectedColor: $quickColor)

                Spacer()

                Button {
                    saveQuickNote()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: effectiveScheduledDate == nil ? "checkmark" : "bell.badge.fill")
                        Text(effectiveScheduledDate == nil ? "Lưu ghi chú" : "Lưu & Báo hạn")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(quickColor.accentColor, in: Capsule())
                }
                .disabled(quickTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && quickContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity((quickTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && quickContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ? 0.5 : 1)
            }
        }
        .padding(16)
        .background(
            quickColor.backgroundColor.opacity(theme.cardOpacity),
            in: RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous)
        )
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }

    private func saveQuickNote() {
        viewModel.saveQuickHomeNote(
            title: quickTitle,
            content: quickContent,
            color: quickColor,
            pinToWidget: pinToWidget,
            scheduledDate: effectiveScheduledDate
        )
        quickTitle = ""
        quickContent = ""
        selectedPreset = nil
        isCustomDateEnabled = false
        isComposerFocused = false
    }

    // MARK: - Next Deadline Hero Card

    private func nextDeadlineCard(task: ReminderTask) -> some View {
        let isLiveActive = liveActivityManager.activeTaskID == task.id
        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label(task.isOverdue ? "ĐANG QUÁ HẠN" : "HẠN CHÓT GẦN NHẤT", systemImage: task.isOverdue ? "exclamationmark.triangle.fill" : "flame.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(task.isOverdue ? .red : .orange)

                Spacer()

                CountdownBadge(dueDate: task.dueDate, isCompleted: task.isCompleted)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                HStack(spacing: 10) {
                    Label(task.dueDate.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                    Label(task.energyLevel.shortTitle, systemImage: task.energyLevel.iconName)
                        .foregroundStyle(task.energyLevel.color)
                    if let buddy = task.accountabilityBuddyName, !buddy.isEmpty {
                        Label(buddy, systemImage: "person.fill")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            // Inline Substeps (if broken down via Chia nhỏ)
            if !task.substeps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: task.substepProgress)
                        .tint(accent)
                    ForEach(task.substeps) { step in
                        Button {
                            viewModel.toggleSubstep(taskID: task.id, substepID: step.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: step.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(step.isDone ? .green : accent)
                                Text(step.title)
                                    .font(.caption)
                                    .strikethrough(step.isDone)
                                    .foregroundStyle(step.isDone ? .secondary : .primary)
                                Spacer()
                                Text("\(step.estimatedMinutes)p")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // Primary action bar
            HStack(spacing: 8) {
                Button {
                    viewModel.toggleTask(task)
                } label: {
                    Label("Hoàn thành", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.green)
                }
                .buttonStyle(.plain)

                // Smart Snooze Menu
                Menu {
                    ForEach(SmartSnoozeOption.allCases) { opt in
                        Button {
                            viewModel.smartSnooze(task, option: opt)
                        } label: {
                            Label(opt.rawValue, systemImage: opt.iconName)
                        }
                    }
                } label: {
                    Label("Hoãn", systemImage: "zzz")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.orange)
                }

                Button {
                    viewModel.toggleLiveActivity(for: task)
                } label: {
                    Label(isLiveActive ? "Đang bật đảo" : "Đảo trực tiếp", systemImage: isLiveActive ? "dot.radiowaves.left.and.right" : "platter.filled.top.iphone")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(isLiveActive ? accent : accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(isLiveActive ? .white : accent)
                }
                .buttonStyle(.plain)
            }

            // Anti-procrastination + Accountability row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.magicBreakdown(for: task)
                    } label: {
                        Label("Chia nhỏ (5–10p)", systemImage: "wand.and.stars")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.purple.opacity(0.14), in: Capsule())
                            .foregroundStyle(.purple)
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.startTwoMinuteMicroStart(for: task)
                    } label: {
                        Label("Làm thử 2 phút", systemImage: "bolt.circle.fill")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.mint.opacity(0.22), in: Capsule())
                            .foregroundStyle(.teal)
                    }
                    .buttonStyle(.plain)

                    ShareLink(item: viewModel.accountabilityPingMessage(for: task)) {
                        Label("Nhắc người đồng hành", systemImage: "paperplane.fill")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.14), in: Capsule())
                            .foregroundStyle(.blue)
                    }
                }
            }
        }
        .padding(16)
        .themedCard(theme, borderColor: task.isOverdue ? Color.red.opacity(0.45) : .clear, borderWidth: task.isOverdue ? 1.5 : 0)
    }

    // MARK: - Milestone Countdown Preview Card

    private func milestonePreviewCard(_ milestone: ReminderTask) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Cột mốc sắp tới", systemImage: "flag.checkered")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accent)
                Spacer()
                Text("Còn \(max(0, milestone.daysUntilDue)) ngày")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(accent.opacity(0.14), in: Capsule())
                    .foregroundStyle(accent)
            }
            Text(milestone.title)
                .font(.subheadline.weight(.bold))
            ProgressView(value: milestone.substepProgress)
                .tint(accent)
            Text("Tiến độ: \(Int(milestone.substepProgress * 100))% (\(milestone.substeps.filter(\.isDone).count)/\(max(1, milestone.substeps.count)) bước nhỏ)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .themedCard(theme)
        .onTapGesture {
            viewModel.editingTask = milestone
        }
    }

    // MARK: - Today's Tasks Section

    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Nhắc việc hôm nay (\(viewModel.todayTasks.count))")
                    .font(.headline)
                    .foregroundStyle(lightHeader ? .white : .primary)
                Spacer()
                Button("Xem tất cả") {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.selectedHomeSection = .calendarTasks
                    }
                }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(lightHeader ? .white.opacity(0.92) : accent)
            }

            if viewModel.todayTasks.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.isTiredMode ? "Không có việc nhẹ nào hôm nay — hãy nghỉ ngơi!" : "Tuyệt vời! Hôm nay không còn việc gấp")
                            .font(.subheadline.weight(.semibold))
                        Text("Bạn có thể viết ghi chú nhanh ở trên hoặc tạo lịch hẹn mới.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .themedCard(theme)
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.todayTasks.prefix(4)) { task in
                        TaskRowCard(task: task)
                    }
                }
            }
        }
    }

    // MARK: - Pinned Sticky Notes Section

    private var pinnedNotesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Đang ghim màn hình chính (\(viewModel.pinnedNotes.count))", systemImage: "pin.fill")
                    .font(.headline)
                    .foregroundStyle(lightHeader ? .white : .primary)
                Spacer()
                Button("Quản lý") {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.selectedHomeSection = .notes
                    }
                }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(lightHeader ? .white.opacity(0.92) : accent)
            }

            if viewModel.pinnedNotes.isEmpty {
                Text("Chưa có ghi chú nào được ghim lên màn hình chính.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .themedCard(theme)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(viewModel.pinnedNotes) { note in
                            Button {
                                viewModel.editingNote = note
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(note.displayTitle)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(note.color.inkColor)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "pin.fill")
                                            .font(.caption2)
                                            .foregroundStyle(note.color.accentColor)
                                    }
                                    Text(note.content)
                                        .font(.caption)
                                        .foregroundStyle(note.color.inkColor.opacity(0.85))
                                        .lineLimit(4)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                    Text(note.updatedAt.formatted(date: .omitted, time: .shortened))
                                        .font(.caption2)
                                        .foregroundStyle(note.color.accentColor)
                                }
                                .padding(12)
                                .frame(width: 175, height: 132, alignment: .topLeading)
                                .background(note.color.backgroundColor.opacity(theme.cardOpacity), in: RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Unified Sub-View 1: Tổng quan

    @ViewBuilder
    private var overviewContent: some View {
        voiceQuickReminderBar
        quickNoteComposerCard

        // 1. Hạn chót gần nhất (chỉ hiển thị dựa trên công việc người dùng đã tạo)
        if let urgentTask = viewModel.nextUrgentDeadline {
            nextDeadlineCard(task: urgentTask)
        }

        // 2. Công việc cần làm lên TRÊN trước
        todayTasksSection

        if let milestone = viewModel.milestoneTasks.first {
            milestonePreviewCard(milestone)
        }

        // 3. Sau đó mới đến Lịch tháng có chấm đỏ
        MonthlyCalendarCard(compactMode: true)

        // 4. Ghi chú đang ghim (nếu người dùng đã tạo)
        pinnedNotesSection
    }

    // MARK: - Unified Sub-View 2: Công việc (Danh sách công việc lên trên, Lịch tháng ở dưới)

    @ViewBuilder
    private var calendarAndTasksContent: some View {
        // Search box + Clear Completed action
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Tìm công việc, nhãn phân loại...", text: $viewModel.searchQuery)
                .font(.subheadline)
            if !viewModel.searchQuery.isEmpty {
                Button {
                    viewModel.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .themedCard(theme)

        // Status filter pills
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TaskFilter.allCases) { filter in
                    let selected = viewModel.taskFilter == filter
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            viewModel.taskFilter = filter
                        }
                    } label: {
                        Text(filter.rawValue)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .liquidGlassPill(theme, isActive: selected)
                            .foregroundStyle(selected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }

        // Energy filter pills
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    viewModel.selectedEnergyFilter = nil
                    viewModel.isTiredMode = false
                } label: {
                    Text("Mọi năng lượng")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .liquidGlassPill(theme, isActive: viewModel.selectedEnergyFilter == nil && !viewModel.isTiredMode)
                        .foregroundStyle(viewModel.selectedEnergyFilter == nil && !viewModel.isTiredMode ? .white : .primary)
                }
                .buttonStyle(.plain)

                ForEach(EnergyLevel.allCases) { level in
                    let active = viewModel.selectedEnergyFilter == level
                    Button {
                        viewModel.isTiredMode = false
                        viewModel.selectedEnergyFilter = active ? nil : level
                    } label: {
                        Label(level.title, systemImage: level.iconName)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(active ? level.color : Color.clear, in: Capsule())
                            .liquidGlassPill(theme, isActive: false)
                            .foregroundStyle(active ? .white : level.color)
                    }
                    .buttonStyle(.plain)
                }
            }
        }

        // Quick bulk cleanup bar for completed tasks
        if viewModel.completedTasksCount > 0 {
            HStack {
                Label("Có \(viewModel.completedTasksCount) việc đã hoàn thành", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.green)
                Spacer()
                Button(role: .destructive) {
                    viewModel.clearCompletedTasks()
                } label: {
                    Label("Loại bỏ việc đã xong", systemImage: "trash")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.14), in: Capsule())
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .themedCard(theme)
        }

        // 1. Công việc cần làm hiển thị TRÊN CÙNG
        if viewModel.filteredTasks.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "bell.slash")
                    .font(.title)
                    .foregroundStyle(.secondary)
                Text("Chưa có công việc nào trong mục này")
                    .font(.subheadline.weight(.bold))
                Text("Chạm \"+ Tạo nhắc việc\" hoặc nút Micro để thêm mới.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .themedCard(theme)
        } else {
            VStack(spacing: 9) {
                ForEach(viewModel.filteredTasks) { task in
                    TaskRowCard(task: task)
                }
            }
        }

        // 2. Lịch tháng có chấm đỏ hiển thị Ở DƯỚI danh sách công việc
        MonthlyCalendarCard(compactMode: false)
    }

    // MARK: - Unified Sub-View 3: Ghi chú

    private var displayedBoardNotes: [StickyNote] {
        let base = showPinnedNotesOnly ? viewModel.notes.filter(\.isPinnedToWidget) : viewModel.notes
        let q = noteSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = q.isEmpty ? base : base.filter {
            $0.title.lowercased().contains(q) || $0.content.lowercased().contains(q)
        }
        return filtered.sorted {
            if $0.isPinnedToWidget != $1.isPinnedToWidget { return $0.isPinnedToWidget }
            if $0.pinOrder != $1.pinOrder { return $0.pinOrder < $1.pinOrder }
            return $0.updatedAt > $1.updatedAt
        }
    }

    @ViewBuilder
    private var stickyNotesBoardContent: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Tìm ghi chú...", text: $noteSearchText)
                    .font(.subheadline)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .themedCard(theme)

            Button {
                viewModel.isShowingQuickNoteSheet = true
            } label: {
                Label("Ghi chú", systemImage: "plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(accent, in: Capsule())
            }
            .buttonStyle(.plain)
        }

        Picker("Lọc ghi chú", selection: $showPinnedNotesOnly) {
            Text("Tất cả (\(viewModel.notes.count))").tag(false)
            Text("Đang ghim (\(viewModel.pinnedNotes.count))").tag(true)
        }
        .pickerStyle(.segmented)

        if displayedBoardNotes.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "note.text.badge.plus")
                    .font(.title)
                    .foregroundStyle(.secondary)
                Text("Chưa có ghi chú")
                    .font(.subheadline.weight(.bold))
                Text("Tạo ghi chú dính màu để ghim lên màn hình chính.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .themedCard(theme)
        } else {
            LazyVGrid(columns: noteGridColumns, spacing: 12) {
                ForEach(displayedBoardNotes) { note in
                    boardStickyCard(note)
                }
            }
        }
    }

    private func boardStickyCard(_ note: StickyNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(note.displayTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(note.color.inkColor)
                    .lineLimit(2)

                Spacer(minLength: 4)

                Button {
                    viewModel.togglePinNote(note)
                } label: {
                    Image(systemName: note.isPinnedToWidget ? "pin.fill" : "pin")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(note.isPinnedToWidget ? note.color.accentColor : note.color.inkColor.opacity(0.4))
                        .padding(6)
                        .background(Color.white.opacity(0.65), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Text(note.content)
                .font(.caption)
                .foregroundStyle(note.color.inkColor.opacity(0.85))
                .lineLimit(6)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 4)

            HStack {
                Text(note.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(note.color.accentColor)
                Spacer()
                if note.linkedTaskId != nil {
                    Image(systemName: "bell.fill")
                        .font(.caption2)
                        .foregroundStyle(note.color.accentColor)
                }
            }
        }
        .padding(14)
        .frame(minHeight: 152, alignment: .topLeading)
        .background(note.color.backgroundColor.opacity(theme.cardOpacity), in: RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
        .onTapGesture {
            viewModel.editingNote = note
        }
        .contextMenu {
            Button {
                viewModel.togglePinNote(note)
            } label: {
                Label(note.isPinnedToWidget ? "Bỏ ghim màn hình chính" : "Ghim lên màn hình chính", systemImage: note.isPinnedToWidget ? "pin.slash" : "pin.fill")
            }

            Button {
                viewModel.convertNoteToTask(note)
            } label: {
                Label("Chuyển thành nhắc việc có chuông", systemImage: "bell.badge.plus")
            }

            Button(role: .destructive) {
                viewModel.deleteNote(note)
            } label: {
                Label("Xóa ghi chú", systemImage: "trash")
            }
        }
    }
}
