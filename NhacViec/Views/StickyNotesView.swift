import SwiftUI

struct StickyNotesView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var searchText: String = ""
    @State private var showPinnedOnly: Bool = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var displayedNotes: [StickyNote] {
        let base = showPinnedOnly ? viewModel.notes.filter(\.isPinnedToWidget) : viewModel.notes
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = q.isEmpty ? base : base.filter {
            $0.title.lowercased().contains(q) || $0.content.lowercased().contains(q)
        }
        return filtered.sorted {
            if $0.isPinnedToWidget != $1.isPinnedToWidget { return $0.isPinnedToWidget }
            if $0.pinOrder != $1.pinOrder { return $0.pinOrder < $1.pinOrder }
            return $0.updatedAt > $1.updatedAt
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackgroundView(config: viewModel.preferences.theme, customImage: viewModel.customBackgroundImage)

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Picker("Lọc", selection: $showPinnedOnly) {
                            Text("Tất cả (\(viewModel.notes.count))").tag(false)
                            Text("Đang ghim (\(viewModel.pinnedNotes.count))").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)

                        if displayedNotes.isEmpty {
                            ContentUnavailableView(
                                "Chưa có ghi chú",
                                systemImage: "note.text.badge.plus",
                                description: Text("Tạo ghi chú dính màu để ghim lên màn hình chính.")
                            )
                            .padding(.top, 40)
                        } else {
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(displayedNotes) { note in
                                    stickyCard(note)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    .padding(.vertical, 10)
                }
            }
            .navigationTitle("Ghi chú dính màu")
            .searchable(text: $searchText, prompt: "Tìm ghi chú...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.isShowingQuickNoteSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                            Text("Viết ghi chú")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo, in: Capsule())
                    }
                }
            }
        }
    }

    private func stickyCard(_ note: StickyNote) -> some View {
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
                        .background(Color.white.opacity(0.6), in: Circle())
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
        .frame(minHeight: 158, alignment: .topLeading)
        .background(note.color.backgroundColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 3)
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

struct NoteEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let originalNote: StickyNote
    private let onSave: (StickyNote) -> Void
    private let onDelete: () -> Void
    private let onConvertToTask: () -> Void

    @State private var title: String
    @State private var content: String
    @State private var color: StickyNoteColor
    @State private var isPinnedToWidget: Bool

    init(
        note: StickyNote,
        onSave: @escaping (StickyNote) -> Void,
        onDelete: @escaping () -> Void,
        onConvertToTask: @escaping () -> Void
    ) {
        self.originalNote = note
        self.onSave = onSave
        self.onDelete = onDelete
        self.onConvertToTask = onConvertToTask
        _title = State(initialValue: note.title)
        _content = State(initialValue: note.content)
        _color = State(initialValue: note.color)
        _isPinnedToWidget = State(initialValue: note.isPinnedToWidget)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Tiêu đề ghi chú...", text: $title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(color.inkColor)

                    Divider()

                    TextEditor(text: $content)
                        .font(.body)
                        .foregroundStyle(color.inkColor)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 200)
                }
                .padding(16)
                .background(color.backgroundColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                HStack {
                    StickyColorMenuButton(selectedColor: $color)
                    Spacer()
                    Toggle(isOn: $isPinnedToWidget) {
                        Label("Ghim màn hình", systemImage: "pin.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .fixedSize()
                    .tint(.indigo)
                }

                HStack(spacing: 12) {
                    Button {
                        onConvertToTask()
                    } label: {
                        Label("Đặt chuông báo hạn", systemImage: "bell.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.indigo.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.indigo)
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Xóa", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(16)
            .navigationTitle("Chỉnh sửa ghi chú")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        var updated = originalNote
                        updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.content = content.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.color = color
                        updated.isPinnedToWidget = isPinnedToWidget
                        updated.updatedAt = Date()
                        onSave(updated)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
