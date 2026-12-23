import SwiftUI

struct HomeDashboardView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared

    @State private var quickTitle: String = ""
    @State private var quickContent: String = ""
    @State private var quickColor: StickyNoteColor = .sunshine
    @State private var pinToWidget: Bool = true
    @State private var deadlinePreset: QuickDeadlinePreset = .none
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // 1. Instant Quick Note Composer right on the Home Screen
                    quickNoteComposerCard

                    // 2. Nearest Deadline Countdown + Dynamic Island Toggle
                    if let urgentTask = viewModel.nextUrgentDeadline {
                        nextDeadlineCard(task: urgentTask)
                    }

                    // 3. Today's Tasks & Deadlines
                    todayTasksSection

                    // 4. Pinned Sticky Notes preview (mirrors iPhone Home Screen Widget)
                    pinnedNotesSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Nhắc Việc")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.isCreatingNewTask = true
                    } label: {
                        Label("Thêm nhắc việc", systemImage: "plus.circle.fill")
                            .font(.title3)
                    }
                }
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

    // MARK: - Quick Note Composer Card

    private var quickNoteComposerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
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
                        Text(pinToWidget ? "Ghim Widget" : "Không ghim")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(pinToWidget ? quickColor.accentColor : quickColor.inkColor.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.65), in: Capsule())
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
                    .frame(minHeight: 74, maxHeight: 130)
                    .focused($isComposerFocused)
            }
            .padding(8)
            .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Quick deadline preset strip (turns note into an alarmed reminder in 1 tap)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(QuickDeadlinePreset.allCases) { preset in
                        let isSelected = deadlinePreset == preset
                        Button {
                            deadlinePreset = preset
                        } label: {
                            HStack(spacing: 4) {
                                if preset != .none {
                                    Image(systemName: "bell.fill")
                                        .font(.caption2)
                                }
                                Text(preset.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                isSelected ? quickColor.accentColor : Color.white.opacity(0.65),
                                in: Capsule()
                            )
                            .foregroundStyle(isSelected ? Color.white : quickColor.inkColor)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Color dots + Save action
            HStack {
                HStack(spacing: 8) {
                    ForEach(StickyNoteColor.allCases) { colorOption in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                quickColor = colorOption
                            }
                        } label: {
                            Circle()
                                .fill(colorOption.backgroundColor)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            quickColor == colorOption ? colorOption.accentColor : Color.black.opacity(0.15),
                                            lineWidth: quickColor == colorOption ? 2.5 : 1
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                Button {
                    saveQuickNote()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: deadlinePreset == .none ? "checkmark" : "bell.badge.fill")
                        Text(deadlinePreset == .none ? "Lưu ghi chú" : "Lưu & Báo hạn")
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
            deadlinePreset: deadlinePreset
        )
        quickTitle = ""
        quickContent = ""
        deadlinePreset = .none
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

            HStack(spacing: 10) {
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
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.toggleLiveActivity(for: task)
                } label: {
                    Label(isLiveActive ? "Đang bật đảo" : "Dynamic Island", systemImage: isLiveActive ? "dot.radiowaves.left.and.right" : "platter.filled.top.iphone")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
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
                Label("Đang ghim trên Widget (\(viewModel.pinnedNotes.count))", systemImage: "pin.fill")
                    .font(.headline)
                Spacer()
                Button("Quản lý") {
                    viewModel.selectedTab = 2
                }
                .font(.subheadline.weight(.medium))
            }

            if viewModel.pinnedNotes.isEmpty {
                Text("Chưa có ghi chú nào được ghim lên màn hình chính iPhone.")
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
