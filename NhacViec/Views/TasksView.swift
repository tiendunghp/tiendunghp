import SwiftUI

struct TasksView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var showMonthlyCalendar: Bool = false

    private var theme: ThemeConfiguration { viewModel.preferences.theme }
    private var accent: Color { theme.preset.accentColor }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackgroundView(config: theme, customImage: viewModel.customBackgroundImage)

                VStack(spacing: 0) {
                    // View Mode Switcher: Danh sách vs Lịch tháng
                    Picker("Chế độ xem", selection: $showMonthlyCalendar) {
                        Text("Danh sách").tag(false)
                        Text("Lịch tháng").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 6)

                    if showMonthlyCalendar {
                        ScrollView {
                            MonthlyCalendarCard(compactMode: false)
                                .padding(.horizontal, 16)
                                .padding(.top, 6)
                                .padding(.bottom, 28)
                        }
                    } else {
                    // Task Filter Pills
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
                                        .liquidGlassPill(theme, isActive: selected)
                                        .foregroundStyle(selected ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .padding(.bottom, 6)
                    }

                    // Energy Level Filter Strip
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button {
                                viewModel.selectedEnergyFilter = nil
                                viewModel.isTiredMode = false
                            } label: {
                                Text("Mọi năng lượng")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(viewModel.selectedEnergyFilter == nil && !viewModel.isTiredMode ? accent.opacity(0.2) : Color(.secondarySystemGroupedBackground).opacity(theme.cardOpacity), in: Capsule())
                                    .foregroundStyle(viewModel.selectedEnergyFilter == nil && !viewModel.isTiredMode ? accent : .secondary)
                            }
                            .buttonStyle(.plain)

                            ForEach(EnergyLevel.allCases) { level in
                                let active = viewModel.selectedEnergyFilter == level
                                Button {
                                    viewModel.isTiredMode = false
                                    viewModel.selectedEnergyFilter = active ? nil : level
                                } label: {
                                    Label(level.title, systemImage: level.iconName)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(active ? level.color : Color(.secondarySystemGroupedBackground).opacity(theme.cardOpacity), in: Capsule())
                                        .foregroundStyle(active ? .white : level.color)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                    }

                    if viewModel.filteredTasks.isEmpty {
                        ContentUnavailableView(
                            "Không có nhắc việc",
                            systemImage: "bell.slash",
                            description: Text("Chạm \"+ Tạo nhắc việc\" hoặc dùng Bắt việc siêu tốc để thêm công việc mới.")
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

                                        if !task.isCompleted && !task.isSomeday {
                                            Button {
                                                viewModel.moveToSomeday(task)
                                            } label: {
                                                Label("Ủ ý tưởng", systemImage: "tray.and.arrow.down")
                                            }
                                            .tint(.indigo)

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
                        .scrollContentBackground(.hidden)
                    }
                    }
                }
            }
            .navigationTitle("Nhắc việc & Báo hạn")
            .searchable(text: $viewModel.searchQuery, prompt: "Tìm việc, nhãn phân loại...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 8) {
                        Button {
                            viewModel.openInstantVoiceReminder()
                        } label: {
                            Image(systemName: "mic.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(7)
                                .background(Color.red, in: Circle())
                        }
                        .accessibilityLabel("Nhắc việc nhanh bằng giọng nói")

                        Button {
                            viewModel.openNewTaskSheet()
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
                            .background(accent, in: Capsule())
                        }
                    }
                }
            }
        }
    }
}

struct TaskRowCard: View {
    @EnvironmentObject private var viewModel: AppViewModel
    let task: ReminderTask

    private var theme: ThemeConfiguration { viewModel.preferences.theme }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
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

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top) {
                        Text(task.title)
                            .font(.body.weight(.semibold))
                            .strikethrough(task.isCompleted, color: .secondary)
                            .foregroundStyle(task.isCompleted ? .secondary : .primary)
                            .lineLimit(2)

                        Spacer(minLength: 8)

                        if task.isSomeday {
                            Text("Ủ ý tưởng")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.indigo.opacity(0.14), in: Capsule())
                                .foregroundStyle(.indigo)
                        } else {
                            CountdownBadge(dueDate: task.dueDate, isCompleted: task.isCompleted, compact: true)
                        }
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

                        Label(task.energyLevel.shortTitle, systemImage: task.energyLevel.iconName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(task.energyLevel.color)

                        if let triggerLabel = task.contextTrigger.shortLabel {
                            Label(triggerLabel, systemImage: task.contextTrigger.iconName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.teal)
                        }

                        if let repeatLabel = task.repeatRule.shortLabel {
                            Label(repeatLabel, systemImage: "repeat")
                                .font(.caption2)
                                .foregroundStyle(.indigo)
                        }

                        if !task.substeps.isEmpty {
                            Text("\(task.substeps.filter(\.isDone).count)/\(task.substeps.count) bước")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.purple)
                        }

                        Spacer(minLength: 4)

                        Button(role: .destructive) {
                            viewModel.deleteTask(task)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(.red.opacity(0.75))
                                .padding(5)
                                .background(Color.red.opacity(0.10), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Loại bỏ công việc này")
                    }
                }
            }

            if !task.isCompleted && !task.substeps.isEmpty {
                ProgressView(value: task.substepProgress)
                    .tint(theme.preset.accentColor)
            }
        }
        .padding(theme.compactDensity ? 11 : 14)
        .themedCard(theme)
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.editingTask = task
        }
        .contextMenu {
            if !task.isCompleted {
                Button {
                    viewModel.magicBreakdown(for: task)
                } label: {
                    Label("Chia nhỏ thành bước 5–10p", systemImage: "wand.and.stars")
                }

                Button {
                    viewModel.startTwoMinuteMicroStart(for: task)
                } label: {
                    Label("Làm thử 2 phút (120 giây)", systemImage: "bolt.circle.fill")
                }

                Menu("Hoãn thông minh") {
                    ForEach(SmartSnoozeOption.allCases) { opt in
                        Button {
                            viewModel.smartSnooze(task, option: opt)
                        } label: {
                            Label(opt.rawValue, systemImage: opt.iconName)
                        }
                    }
                }

                if task.isSomeday {
                    Button {
                        viewModel.activateFromSomeday(task)
                    } label: {
                        Label("Đưa ra làm tuần này", systemImage: "arrow.up.circle")
                    }
                } else {
                    Button {
                        viewModel.moveToSomeday(task)
                    } label: {
                        Label("Cất vào Hộp Chờ & Ủ ý tưởng", systemImage: "tray.and.arrow.down")
                    }
                }
            }

            Button(role: .destructive) {
                viewModel.deleteTask(task)
            } label: {
                Label("Loại bỏ công việc này", systemImage: "trash")
            }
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
    @State private var energyLevel: EnergyLevel
    @State private var estimatedMinutes: Int
    @State private var contextCategory: ContextCategory
    @State private var contextTrigger: ContextTrigger
    @State private var isSomeday: Bool
    @State private var isMilestone: Bool
    @State private var buddyName: String
    @State private var attachedURL: String
    @State private var substeps: [TaskSubstep]

    init(task: ReminderTask?, initialDueDate: Date? = nil, onSave: @escaping (ReminderTask) -> Void) {
        self.existingTask = task
        self.onSave = onSave
        let prefs = AppGroupStore.shared.loadPreferences()
        _title = State(initialValue: task?.title ?? "")
        _notes = State(initialValue: task?.notes ?? "")
        _dueDate = State(initialValue: task?.dueDate ?? initialDueDate ?? Date().addingTimeInterval(3600))
        _priority = State(initialValue: task?.priority ?? .high)
        _repeatRule = State(initialValue: task?.repeatRule ?? .none)
        _advanceAlerts = State(initialValue: Set(task?.advanceAlerts ?? prefs.defaultAdvanceAlerts))
        _alarmSound = State(initialValue: task?.alarmSound ?? prefs.defaultSound)
        _isTimeSensitive = State(initialValue: task?.isTimeSensitive ?? prefs.defaultTimeSensitive)
        _snoozeMinutes = State(initialValue: task?.snoozeMinutes ?? prefs.defaultSnoozeMinutes)
        _tagInput = State(initialValue: task?.tags.joined(separator: ", ") ?? "")
        _energyLevel = State(initialValue: task?.energyLevel ?? .medium)
        _estimatedMinutes = State(initialValue: task?.estimatedMinutes ?? 15)
        _contextCategory = State(initialValue: task?.contextCategory ?? .work)
        _contextTrigger = State(initialValue: task?.contextTrigger ?? .none)
        _isSomeday = State(initialValue: task?.isSomeday ?? false)
        _isMilestone = State(initialValue: task?.isMilestone ?? false)
        _buddyName = State(initialValue: task?.accountabilityBuddyName ?? "")
        _attachedURL = State(initialValue: task?.attachedURL ?? "")
        _substeps = State(initialValue: task?.substeps ?? [])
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
                    TextField("Liên kết đính kèm (tùy chọn)", text: $attachedURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                }

                Section("Mức năng lượng & Ngữ cảnh") {
                    Picker("Mức năng lượng", selection: $energyLevel) {
                        ForEach(EnergyLevel.allCases) { level in
                            Label(level.title, systemImage: level.iconName).tag(level)
                        }
                    }

                    Stepper("Thời lượng dự kiến: \(estimatedMinutes) phút", value: $estimatedMinutes, in: 5...180, step: 5)

                    Picker("Nhóm chế độ Tập trung", selection: $contextCategory) {
                        ForEach(ContextCategory.allCases) { cat in
                            Label(cat.title, systemImage: cat.iconName).tag(cat)
                        }
                    }

                    Picker("Điều kiện kích hoạt", selection: $contextTrigger) {
                        ForEach(ContextTrigger.allCases) { trig in
                            Label(trig.title, systemImage: trig.iconName).tag(trig)
                        }
                    }
                }

                Section("Chống trì hoãn & Chia nhỏ việc") {
                    Button {
                        let draft = ReminderTask(title: title.isEmpty ? "Công việc mới" : title, notes: notes, dueDate: dueDate)
                        substeps = SmartTaskBreakdownEngine.generateSteps(for: draft)
                        FeedbackService.shared.gentleTap()
                    } label: {
                        Label("Tự động chia nhỏ thành bước 5–10 phút", systemImage: "wand.and.stars")
                    }

                    ForEach($substeps) { $step in
                        HStack {
                            Button {
                                step.isDone.toggle()
                                FeedbackService.shared.substepToggled()
                            } label: {
                                Image(systemName: step.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(step.isDone ? .green : .indigo)
                            }
                            .buttonStyle(.plain)
                            TextField("Bước nhỏ", text: $step.title)
                                .font(.subheadline)
                            Text("\(step.estimatedMinutes)p")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle("Cất vào Hộp Chờ & Ủ ý tưởng (nhắc Chủ Nhật)", isOn: $isSomeday)
                        .tint(.indigo)

                    Toggle("Đánh dấu là Cột mốc lớn (đếm ngược trên màn hình chính)", isOn: $isMilestone)
                        .tint(.purple)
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
                                if isOn { advanceAlerts.insert(alert) }
                                else { advanceAlerts.remove(alert) }
                            }
                        ))
                        .tint(.indigo)
                    }
                }

                Section("Chuông báo & Người đồng hành") {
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

                    TextField("Tên người đồng hành (tùy chọn)", text: $buddyName)
                }

                if let existingTask {
                    Section {
                        Button {
                            viewModel.startTwoMinuteMicroStart(for: existingTask)
                            dismiss()
                        } label: {
                            Label("Bắt đầu Làm thử 2 phút (120 giây)", systemImage: "bolt.circle.fill")
                        }

                        Button {
                            viewModel.toggleLiveActivity(for: existingTask)
                        } label: {
                            Label("Bật/tắt đếm ngược Đảo trực tiếp", systemImage: "platter.filled.top.iphone")
                        }

                        ShareLink(item: viewModel.accountabilityPingMessage(for: existingTask)) {
                            Label("Gửi nhắc nhẹ cho người đồng hành", systemImage: "paperplane.fill")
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
                            energyLevel: energyLevel,
                            estimatedMinutes: estimatedMinutes,
                            contextCategory: contextCategory,
                            contextTrigger: contextTrigger,
                            substeps: substeps,
                            snoozeCount: existingTask?.snoozeCount ?? 0,
                            isSomeday: isSomeday,
                            isMilestone: isMilestone,
                            attachedURL: attachedURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : attachedURL.trimmingCharacters(in: .whitespacesAndNewlines),
                            accountabilityBuddyName: buddyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : buddyName.trimmingCharacters(in: .whitespacesAndNewlines),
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
