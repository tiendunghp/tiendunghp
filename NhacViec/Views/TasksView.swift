import SwiftUI

struct TasksView: View {
    @EnvironmentObject private var viewModel: AppViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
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
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(selected ? Color.indigo : Color(.secondarySystemGroupedBackground), in: Capsule())
                                    .foregroundStyle(selected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }

                if viewModel.filteredTasks.isEmpty {
                    ContentUnavailableView(
                        "Không có nhắc việc",
                        systemImage: "bell.slash",
                        description: Text("Chạm \"+ Tạo nhắc việc\" để thêm công việc mới kèm chuông báo và lịch lặp.")
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach(viewModel.filteredTasks) { task in
                            TaskRowCard(task: task)
                                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        viewModel.toggleTask(task)
                                    } label: {
                                        Label(task.isCompleted ? "Mở lại" : "Xong", systemImage: "checkmark.circle.fill")
                                    }
                                    .tint(.green)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        viewModel.deleteTask(task)
                                    } label: {
                                        Label("Xóa", systemImage: "trash")
                                    }

                                    if !task.isCompleted {
                                        Button {
                                            viewModel.snoozeTask(task, minutes: 15)
                                        } label: {
                                            Label("+15p", systemImage: "zzz")
                                        }
                                        .tint(.orange)
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Nhắc việc & Báo hạn")
            .searchable(text: $viewModel.searchQuery, prompt: "Tìm việc, nhãn phân loại...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.isCreatingNewTask = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                            Text("Tạo nhắc việc")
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
}

struct TaskRowCard: View {
    @EnvironmentObject private var viewModel: AppViewModel
    let task: ReminderTask

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                viewModel.toggleTask(task)
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.isCompleted ? .green : task.priority.color)
                    .padding(.top, 2)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Text(task.title)
                        .font(.body.weight(.semibold))
                        .strikethrough(task.isCompleted, color: .secondary)
                        .foregroundStyle(task.isCompleted ? .secondary : .primary)
                        .lineLimit(2)

                    Spacer(minLength: 8)

                    CountdownBadge(dueDate: task.dueDate, isCompleted: task.isCompleted, compact: true)
                }

                if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    Label(task.dueDate.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar.badge.clock")
                        .font(.caption2)
                        .foregroundStyle(task.isOverdue ? .red : .secondary)

                    if let repeatLabel = task.repeatRule.shortLabel {
                        Label(repeatLabel, systemImage: "repeat")
                            .font(.caption2)
                            .foregroundStyle(.indigo)
                    }

                    if task.isTimeSensitive {
                        Label("Gấp", systemImage: "bell.and.waves.left.and.right.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                    }

                    if !task.advanceAlerts.isEmpty {
                        Text(task.advanceAlerts.map(\.shortTitle).joined(separator: ", "))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.editingTask = task
        }
    }
}

struct TaskEditorSheet: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    private let existingTask: ReminderTask?
    private let onSave: (ReminderTask) -> Void

    @State private var title: String
    @State private var notes: String
    @State private var dueDate: Date
    @State private var priority: TaskPriority
    @State private var repeatRule: RepeatRule
    @State private var advanceAlerts: Set<AdvanceReminder>
    @State private var alarmSound: AlarmSoundOption
    @State private var isTimeSensitive: Bool
    @State private var snoozeMinutes: Int
    @State private var tagInput: String

    init(task: ReminderTask?, onSave: @escaping (ReminderTask) -> Void) {
        self.existingTask = task
        self.onSave = onSave
        let prefs = AppGroupStore.shared.loadPreferences()
        _title = State(initialValue: task?.title ?? "")
        _notes = State(initialValue: task?.notes ?? "")
        _dueDate = State(initialValue: task?.dueDate ?? Date().addingTimeInterval(3600))
        _priority = State(initialValue: task?.priority ?? .high)
        _repeatRule = State(initialValue: task?.repeatRule ?? .none)
        _advanceAlerts = State(initialValue: Set(task?.advanceAlerts ?? prefs.defaultAdvanceAlerts))
        _alarmSound = State(initialValue: task?.alarmSound ?? prefs.defaultSound)
        _isTimeSensitive = State(initialValue: task?.isTimeSensitive ?? prefs.defaultTimeSensitive)
        _snoozeMinutes = State(initialValue: task?.snoozeMinutes ?? prefs.defaultSnoozeMinutes)
        _tagInput = State(initialValue: task?.tags.joined(separator: ", ") ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Nội dung nhắc việc") {
                    TextField("Tên công việc hoặc hạn chót...", text: $title)
                        .font(.body.weight(.semibold))
                    TextField("Ghi chú chi tiết (tùy chọn)", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                    TextField("Nhãn phân loại (cách nhau bằng dấu phẩy)", text: $tagInput)
                }

                Section("Thời gian & Lặp lại") {
                    DatePicker("Hạn chót", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])

                    Picker("Lặp lại", selection: $repeatRule) {
                        ForEach(RepeatRule.allCases) { rule in
                            Text(rule.title).tag(rule)
                        }
                    }

                    Picker("Mức ưu tiên", selection: $priority) {
                        ForEach(TaskPriority.allCases) { p in
                            Label(p.title, systemImage: p.iconName).tag(p)
                        }
                    }
                }

                Section("Báo trước hạn") {
                    ForEach(AdvanceReminder.allCases) { alert in
                        Toggle(alert.title, isOn: Binding(
                            get: { advanceAlerts.contains(alert) },
                            set: { isOn in
                                if isOn {
                                    advanceAlerts.insert(alert)
                                } else {
                                    advanceAlerts.remove(alert)
                                }
                            }
                        ))
                        .tint(.indigo)
                    }
                }

                Section {
                    NavigationLink {
                        AlarmSoundPickerView(selectedSound: $alarmSound)
                    } label: {
                        HStack {
                            Label("Âm thanh chuông", systemImage: "bell.and.waves.left.and.right")
                            Spacer()
                            Text(alarmSound.title)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle(isOn: $isTimeSensitive) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Báo khẩn cấp")
                            Text("Vượt chế độ Tập trung và nhắc lại khi quá hạn 5 phút, 15 phút")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.orange)

                    Picker("Thời gian báo lại", selection: $snoozeMinutes) {
                        Text("5 phút").tag(5)
                        Text("10 phút").tag(10)
                        Text("15 phút").tag(15)
                        Text("30 phút").tag(30)
                        Text("1 giờ").tag(60)
                    }
                } header: {
                    Text("Chuông báo & Nhắc gắt")
                }

                if let existingTask {
                    Section {
                        Button {
                            viewModel.toggleLiveActivity(for: existingTask)
                        } label: {
                            Label("Bật/tắt đếm ngược Đảo trực tiếp", systemImage: "platter.filled.top.iphone")
                        }

                        Button(role: .destructive) {
                            viewModel.deleteTask(existingTask)
                            dismiss()
                        } label: {
                            Label("Xóa nhắc việc này", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(existingTask == nil ? "Tạo nhắc việc" : "Sửa nhắc việc")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        let parsedTags = tagInput
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }

                        let task = ReminderTask(
                            id: existingTask?.id ?? UUID(),
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                            dueDate: dueDate,
                            isCompleted: existingTask?.isCompleted ?? false,
                            completedAt: existingTask?.completedAt,
                            priority: priority,
                            repeatRule: repeatRule,
                            advanceAlerts: Array(advanceAlerts).sorted { $0.rawValue < $1.rawValue },
                            alarmSound: alarmSound,
                            isTimeSensitive: isTimeSensitive,
                            snoozeMinutes: snoozeMinutes,
                            tags: parsedTags,
                            createdAt: existingTask?.createdAt ?? Date(),
                            updatedAt: Date()
                        )
                        onSave(task)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
