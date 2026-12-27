import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var liveActivityManager = LiveActivityManager.shared
    @State private var isIslandExpanded: Bool = false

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

                    SettingsView()
                        .tabItem {
                            Label("Cài đặt", systemImage: "gearshape.fill")
                        }
                        .tag(3)
                }
                .tint(.indigo)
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
        .sheet(isPresented: $viewModel.isShowingQuickNoteSheet) {
            QuickNoteModalView()
                .environmentObject(viewModel)
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .sheet(isPresented: $viewModel.isCreatingNewTask) {
            TaskEditorSheet(task: nil) { newTask in
                viewModel.upsertTask(newTask)
            }
            .environmentObject(viewModel)
            .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .sheet(item: $viewModel.editingTask) { task in
            TaskEditorSheet(task: task) { updated in
                viewModel.upsertTask(updated)
            }
            .environmentObject(viewModel)
            .environment(\.locale, Locale(identifier: "vi_VN"))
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
        }
    }

    /// Always-working Vietnamese "Đảo trực tiếp" countdown pill (mirrors & backs up native iOS Dynamic Island / Lock Screen Live Activity).
    private func floatingLiveIslandBar(task: ReminderTask) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                isIslandExpanded.toggle()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: task.isOverdue ? "exclamationmark.triangle.fill" : "alarm.fill")
                        .foregroundStyle(task.isOverdue ? .red : .orange)
                        .font(.subheadline)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Đảo trực tiếp")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.orange)
                        Text(task.title)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(CountdownBadge.format(delta: task.dueDate.timeIntervalSince(context.date)))
                            .font(.caption.weight(.heavy).monospacedDigit())
                            .foregroundStyle(task.isOverdue ? .red : .orange)
                    }

                    Image(systemName: isIslandExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .buttonStyle(.plain)

            if isIslandExpanded {
                HStack(spacing: 8) {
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
