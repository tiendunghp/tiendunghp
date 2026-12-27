import SwiftUI

struct HomeDashboardView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared

    @State private var quickTitle: String = ""
    @State private var quickContent: String = ""
    @State private var quickColor: StickyNoteColor = .sunshine
    @State private var pinToWidget: Bool = true
    @State private var selectedPreset: QuickDeadlinePreset? = nil
    @State private var isCustomDateEnabled: Bool = false
    @State private var customDueDate: Date = Date().addingTimeInterval(3600)
    @FocusState private var isComposerFocused: Bool

    private var effectiveScheduledDate: Date? {
        if isCustomDateEnabled {
            return customDueDate
        }
        return selectedPreset?.targetDate()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Compact single-line personalized title + "+ Tạo nhắc việc" button
                    headerBar

                    // 1. Instant Quick Note Composer right on the Home Screen
                    quickNoteComposerCard

                    // 2. Nearest Deadline Countdown + Đảo trực tiếp Toggle
                    if let urgentTask = viewModel.nextUrgentDeadline {
                        nextDeadlineCard(task: urgentTask)
                    }

                    // 3. Today's Tasks & Deadlines
                    todayTasksSection

                    // 4. Pinned Sticky Notes preview
                    pinnedNotesSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(Color(.systemGroupedBackground))
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Xong") {
                        isComposerFocused = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Compact Single-Line Header

    private var headerBar: some View {
        HStack(spacing: 8) {
            Text("Nhắc Việc cho Lê Tiến Dũng")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .layoutPriority(1)

            Spacer(minLength: 4)

            Button {
                viewModel.isCreatingNewTask = true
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
                .background(Color.indigo, in: Capsule())
            }
            .buttonStyle(.plain)
            .fixedSize()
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
                    .frame(minHeight: 72, maxHeight: 126)
                    .focused($isComposerFocused)
            }
            .padding(8)
            .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Quick deadline strip: Custom Date & Time Picker button + 1-tap presets (no "Chỉ ghi chú")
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
                    .accessibilityLabel("Bỏ chọn ngày giờ")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.68), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Bottom row: Single multi-color dropdown button + Save button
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
        .background(quickColor.backgroundColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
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
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(task.isOverdue ? "ĐANG QUÁ HẠN" : "HẠN CHÓT GẦN NHẤT", systemImage: task.isOverdue ? "exclamationmark.triangle.fill" : "flame.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(task.isOverdue ? .red : .orange)

                Spacer()

                CountdownBadge(dueDate: task.dueDate, isCompleted: task.isCompleted)
            }

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    HStack(spacing: 10) {
                        Label(task.dueDate.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                        Label(task.alarmSound.title, systemImage: "bell.and.waves.left.and.right")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
            }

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

                Button {
                    viewModel.snoozeTask(task, minutes: task.snoozeMinutes)
                } label: {
                    Label("+\(task.snoozeMinutes)p", systemImage: "zzz")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.toggleLiveActivity(for: task)
                } label: {
                    Label(isLiveActive ? "Đang bật đảo" : "Đảo trực tiếp", systemImage: isLiveActive ? "dot.radiowaves.left.and.right" : "platter.filled.top.iphone")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(isLiveActive ? Color.indigo : Color.indigo.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(isLiveActive ? .white : .indigo)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(task.isOverdue ? Color.red.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Today's Tasks Section

    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Nhắc việc hôm nay (\(viewModel.todayTasks.count))")
                    .font(.headline)
                Spacer()
                Button("Xem tất cả") {
                    viewModel.selectedTab = 1
                }
                .font(.subheadline.weight(.medium))
            }

            if viewModel.todayTasks.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tuyệt vời! Hôm nay không còn việc gấp")
                            .font(.subheadline.weight(.semibold))
                        Text("Bạn có thể viết ghi chú nhanh ở trên hoặc tạo lịch hẹn mới.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                Spacer()
                Button("Quản lý") {
                    viewModel.selectedTab = 2
                }
                .font(.subheadline.weight(.medium))
            }

            if viewModel.pinnedNotes.isEmpty {
                Text("Chưa có ghi chú nào được ghim lên màn hình chính.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                                .background(note.color.backgroundColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}
