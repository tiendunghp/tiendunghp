import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var viewModel: AppViewModel

    var body: some View {
        ZStack(alignment: .bottom) {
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

            if let toast = viewModel.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(toast)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial.opacity(0.95), in: Capsule())
                .background(Color.black.opacity(0.75), in: Capsule())
                .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                .padding(.bottom, 64)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.toastMessage)
        .sheet(isPresented: $viewModel.isShowingQuickNoteSheet) {
            QuickNoteModalView()
                .environmentObject(viewModel)
        }
        .sheet(isPresented: $viewModel.isCreatingNewTask) {
            TaskEditorSheet(task: nil) { newTask in
                viewModel.upsertTask(newTask)
            }
            .environmentObject(viewModel)
        }
        .sheet(item: $viewModel.editingTask) { task in
            TaskEditorSheet(task: task) { updated in
                viewModel.upsertTask(updated)
            }
            .environmentObject(viewModel)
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
        }
    }
}
