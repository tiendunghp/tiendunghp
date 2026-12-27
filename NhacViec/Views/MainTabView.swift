import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared
    @State private var isIslandExpanded: Bool = false

    private var accent: Color { viewModel.preferences.theme.preset.accentColor }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                if let liveTask = liveActivityManager.activeTask {
                    floatingLiveIslandBar(task: liveTask)
                        .padding(.horizontal, 14)
                        .padding(.top, 6)
                        .padding(.bottom, 4)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                TabView(selection: $viewModel.selectedTab) {
                    HomeDashboardView()
                        .tabItem {
                            Label("Trang chủ", systemImage: "house.fill")
                        }
                        .tag(0)

                    TasksView()
                        .tabItem {
                            Label("Nhắc việc", systemImage: "bell.badge.fill")
                        }
                        .badge(viewModel.todayTasks.count)
                        .tag(1)

                    StickyNotesView()
                        .tabItem {
                            Label("Ghi chú", systemImage: "note.text")
                        }
                        .tag(2)

                    PlansView()
                        .tabItem {
                            Label("Kế hoạch", systemImage: "map.fill")
                        }
                        .tag(3)

                    SettingsView()
                        .tabItem {
                            Label("Cài đặt", systemImage: "gearshape.fill")
                        }
                        .tag(4)
                }
                .tint(accent)
            }

            if let toast = viewModel.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(toast)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.84), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                .padding(.horizontal, 16)
                .padding(.bottom, 64)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.toastMessage)
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: liveActivityManager.activeTaskID)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: isIslandExpanded)
        .task(id: liveActivityManager.activePlanFocusEndDate) {
            guard liveActivityManager.isPlanFocusSession,
                  let endDate = liveActivityManager.activePlanFocusEndDate else { return }
            let remaining = endDate.timeIntervalSinceNow
            if remaining > 0 {
                try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
            }
            if !Task.isCancelled && liveActivityManager.isPlanFocusSession {
                viewModel.triggerPlanFocusCheckIn()
            }
        }
        .alert(
            "Bạn đã xong bước này chưa?",
            isPresented: Binding(
                get: { viewModel.pendingFocusCheckIn != nil },
                set: { if !$0 { viewModel.pendingFocusCheckIn = nil } }
            ),
            presenting: viewModel.pendingFocusCheckIn
        ) { _ in
            Button("Đã xong — đánh dấu hoàn thành!") {
                viewModel.completePendingFocusCheckIn()
            }
            Button("Thêm 5 phút nữa") {
                viewModel.extendPendingFocusBy5Minutes()
            }
            Button("Để sau", role: .cancel) {
                viewModel.pendingFocusCheckIn = nil
                viewModel.endLiveActivity()
            }
        } message: { checkIn in
            Text("Phiên tập trung cho \"\(checkIn.stepTitle)\" đã kết thúc. Bạn muốn đánh dấu hoàn thành ngay không?")
        }
        .alert(
            "Chỉ làm thử đúng 2 phút thôi!",
            isPresented: Binding(
                get: { viewModel.microStartSuggestionTask != nil },
                set: { if !$0 { viewModel.microStartSuggestionTask = nil } }
            ),
            presenting: viewModel.microStartSuggestionTask
        ) { task in
            Button("Bắt đầu 2 phút (120s)") {
                viewModel.startTwoMinuteMicroStart(for: task)
            }
            Button("Chia nhỏ việc này") {
                viewModel.magicBreakdown(for: task)
                viewModel.microStartSuggestionTask = nil
            }
            Button("Để sau", role: .cancel) {
                viewModel.microStartSuggestionTask = nil
            }
        } message: { task in
            Text("Bạn đã hoãn \"\(task.title)\" hơn 2 lần rồi. Đừng lo — chỉ làm đúng 2 phút thôi, không thích thì nghỉ ngay!")
        }
        .sheet(isPresented: $viewModel.isShowingQuickNoteSheet) {
            QuickNoteModalView()
                .environmentObject(viewModel)
                .environment(\.locale, Locale(identifier: "vi_VN"))
                .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
        .sheet(isPresented: $viewModel.isShowingQuickCaptureSheet, onDismiss: {
            viewModel.autoStartVoiceCapture = false
        }) {
            QuickCaptureToolsSheet(
                selectedMode: viewModel.quickCaptureInitialMode,
                autoStartVoice: viewModel.autoStartVoiceCapture
            )
            .environmentObject(viewModel)
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
        .sheet(isPresented: $viewModel.isShowingThemeStudio) {
            NavigationStack {
                ThemeStudioView()
                    .environmentObject(viewModel)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Xong") { viewModel.isShowingThemeStudio = false }
                        }
                    }
            }
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
        .sheet(isPresented: $viewModel.isCreatingNewTask, onDismiss: {
            viewModel.prefilledTaskDueDate = nil
        }) {
            TaskEditorSheet(task: nil, initialDueDate: viewModel.prefilledTaskDueDate) { newTask in
                viewModel.upsertTask(newTask)
            }
            .environmentObject(viewModel)
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
        .sheet(item: $viewModel.editingTask) { task in
            TaskEditorSheet(task: task) { updated in
                viewModel.upsertTask(updated)
            }
            .environmentObject(viewModel)
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
        .sheet(item: $viewModel.editingNote) { note in
            NoteEditorSheet(note: note) { updated in
                viewModel.upsertNote(updated)
            } onDelete: {
                viewModel.deleteNote(note)
            } onConvertToTask: {
                viewModel.editingNote = nil
                viewModel.convertNoteToTask(note)
            }
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
        }
    }

    private func floatingLiveIslandBar(task: ReminderTask) -> some View {
        let isPlanFocus = liveActivityManager.isPlanFocusSession
        let isTwoMin = liveActivityManager.isTwoMinuteMode
        let targetDate = liveActivityManager.activeCountdownTargetDate ?? task.dueDate
        let tintColor: Color = isPlanFocus ? .cyan : (isTwoMin ? .mint : (task.isOverdue ? .red : .orange))

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                isIslandExpanded.toggle()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: isPlanFocus ? "target" : (isTwoMin ? "bolt.circle.fill" : (task.isOverdue ? "exclamationmark.triangle.fill" : "alarm.fill")))
                        .foregroundStyle(tintColor)
                        .font(.subheadline)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(isPlanFocus ? "Phiên tập trung Kế hoạch" : (isTwoMin ? "Làm thử 2 phút (120s)" : "Đảo trực tiếp"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(tintColor)
                        Text(task.title)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let delta = targetDate.timeIntervalSince(context.date)
                        Text((isPlanFocus || isTwoMin) && delta <= 0 ? "Hết giờ!" : CountdownBadge.format(delta: delta))
                            .font(.caption.weight(.heavy).monospacedDigit())
                            .foregroundStyle(tintColor)
                    }

                    Image(systemName: isIslandExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .buttonStyle(.plain)

            if isIslandExpanded {
                HStack(spacing: 8) {
                    if isPlanFocus {
                        Button {
                            isIslandExpanded = false
                            viewModel.triggerPlanFocusCheckIn()
                        } label: {
                            Label("Xong bước này?", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(Color.green.opacity(0.24), in: Capsule())
                                .foregroundStyle(.green)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            viewModel.snoozeTask(task, minutes: 10)
                        } label: {
                            Label("Báo lại 10p", systemImage: "zzz")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(Color.orange.opacity(0.24), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.toggleTask(task)
                            isIslandExpanded = false
                        } label: {
                            Label("Hoàn thành", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(Color.green.opacity(0.24), in: Capsule())
                                .foregroundStyle(.green)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        isIslandExpanded = false
                        viewModel.endLiveActivity()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .padding(8)
                            .background(Color.white.opacity(0.14), in: Circle())
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Tắt Đảo trực tiếp")
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(red: 0.08, green: 0.09, blue: 0.12), in: RoundedRectangle(cornerRadius: isIslandExpanded ? 22 : 999, style: .continuous))
        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
    }
}
