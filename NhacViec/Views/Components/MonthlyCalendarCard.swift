import SwiftUI

/// Interactive Vietnamese Monthly Calendar with red indicator dots for dates that have reminders.
struct MonthlyCalendarCard: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var displayedMonth: Date = Calendar.current.startOfDay(for: Date())
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    var compactMode: Bool = false

    private var theme: ThemeConfiguration { viewModel.preferences.theme }
    private var accent: Color { theme.preset.accentColor }

    private let calendar: Calendar = {
        var cal = Calendar.current
        cal.locale = Locale(identifier: "vi_VN")
        cal.firstWeekday = 2 // Monday
        return cal
    }()

    private let weekdayHeaders = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    /// Maps startOfDay -> count of active (uncompleted, non-someday) reminders on that day.
    private var activeTaskCountByDay: [Date: Int] {
        var counts: [Date: Int] = [:]
        for task in viewModel.tasks where !task.isSomeday && !task.isCompleted {
            let day = calendar.startOfDay(for: task.dueDate)
            counts[day, default: 0] += 1
        }
        return counts
    }

    /// All reminders (active first, then completed) scheduled on the currently selected day.
    private var selectedDayTasks: [ReminderTask] {
        viewModel.tasks
            .filter { !$0.isSomeday && calendar.isDate($0.dueDate, inSameDayAs: selectedDate) }
            .sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                return lhs.dueDate < rhs.dueDate
            }
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "'Tháng' M, yyyy"
        return f.string(from: displayedMonth)
    }

    private var selectedDayLabel: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "EEEE, dd/MM/yyyy"
        return f.string(from: selectedDate).capitalized
    }

    /// Builds leading nil placeholders + all day Dates in `displayedMonth`.
    private var calendarCells: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }

        let firstDay = monthInterval.start
        // Convert Sunday=1..Saturday=7 into Monday=0..Sunday=6
        let firstWeekday = calendar.component(.weekday, from: firstDay)
        let leadingBlanks = (firstWeekday + 5) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for dayOffset in 0..<dayRange.count {
            if let date = calendar.date(byAdding: .day, value: dayOffset, to: firstDay) {
                cells.append(calendar.startOfDay(for: date))
            }
        }
        return cells
    }

    var body: some View {
        let counts = activeTaskCountByDay

        VStack(alignment: .leading, spacing: 12) {
            // Header: Month title + Prev / Today / Next
            HStack(spacing: 8) {
                Label(monthTitle, systemImage: "calendar")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        let today = calendar.startOfDay(for: Date())
                        displayedMonth = today
                        selectedDate = today
                    }
                    FeedbackService.shared.gentleTap()
                } label: {
                    Text("Hôm nay")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(accent.opacity(0.14), in: Capsule())
                        .foregroundStyle(accent)
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Button {
                        shiftMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.bold))
                            .frame(width: 28, height: 28)
                            .background(Color(.tertiarySystemGroupedBackground).opacity(0.8), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        shiftMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .frame(width: 28, height: 28)
                            .background(Color(.tertiarySystemGroupedBackground).opacity(0.8), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Weekday Header Row (T2 -> CN)
            LazyVGrid(columns: gridColumns, spacing: 4) {
                ForEach(weekdayHeaders, id: \.self) { label in
                    Text(label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(label == "CN" ? .red.opacity(0.85) : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Days Grid with Red Dots for Reminder Days
            LazyVGrid(columns: gridColumns, spacing: 6) {
                ForEach(Array(calendarCells.enumerated()), id: \.offset) { _, dateOpt in
                    if let date = dateOpt {
                        let dayNum = calendar.component(.day, from: date)
                        let isToday = calendar.isDateInToday(date)
                        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                        let taskCount = counts[date] ?? 0

                        Button {
                            withAnimation(.snappy(duration: 0.18)) {
                                selectedDate = date
                            }
                            FeedbackService.shared.gentleTap()
                        } label: {
                            VStack(spacing: 3) {
                                Text("\(dayNum)")
                                    .font(.system(size: compactMode ? 13 : 14, weight: isSelected || isToday ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(
                                        isSelected ? Color.white : (isToday ? accent : .primary)
                                    )
                                    .frame(width: compactMode ? 28 : 30, height: compactMode ? 28 : 30)
                                    .background {
                                        if isSelected {
                                            Circle().fill(accent)
                                        } else if isToday {
                                            Circle()
                                                .fill(accent.opacity(0.14))
                                                .overlay(Circle().strokeBorder(accent, lineWidth: 1.2))
                                        }
                                    }

                                // Red dot(s) marking scheduled reminders on this day
                                HStack(spacing: 2.5) {
                                    if taskCount > 0 {
                                        ForEach(0..<min(taskCount, 3), id: \.self) { _ in
                                            Circle()
                                                .fill(Color.red)
                                                .frame(width: 5, height: 5)
                                        }
                                    } else {
                                        Circle()
                                            .fill(Color.clear)
                                            .frame(width: 5, height: 5)
                                    }
                                }
                                .frame(height: 6)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear
                            .frame(height: compactMode ? 38 : 42)
                    }
                }
            }

            Divider()

            // Selected Day Tasks Summary + Quick Add on That Date
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedDayLabel)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.primary)
                        Text(selectedDayTasks.isEmpty ? "Không có nhắc việc trong ngày này" : "\(selectedDayTasks.count) nhắc việc trong ngày")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        let targetDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate) ?? selectedDate
                        viewModel.openNewTaskSheet(prefilledDate: targetDate)
                    } label: {
                        Label("Thêm ngày này", systemImage: "plus")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(accent.opacity(0.15), in: Capsule())
                            .foregroundStyle(accent)
                    }
                    .buttonStyle(.plain)
                }

                if !selectedDayTasks.isEmpty {
                    VStack(spacing: 6) {
                        ForEach(selectedDayTasks.prefix(compactMode ? 3 : 6)) { task in
                            HStack(spacing: 8) {
                                Button {
                                    viewModel.toggleTask(task)
                                } label: {
                                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(task.isCompleted ? .green : .red)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(task.title)
                                        .font(.caption.weight(.semibold))
                                        .strikethrough(task.isCompleted)
                                        .foregroundStyle(task.isCompleted ? .secondary : .primary)
                                        .lineLimit(1)
                                    Text(task.dueDate.formatted(date: .omitted, time: .shortened))
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(task.isOverdue ? .red : .secondary)
                                }

                                Spacer()

                                Circle()
                                    .fill(task.isCompleted ? Color.green : Color.red)
                                    .frame(width: 7, height: 7)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color(.tertiarySystemGroupedBackground).opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .onTapGesture {
                                viewModel.editingTask = task
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .themedCard(theme)
    }

    private func shiftMonth(by delta: Int) {
        withAnimation(.snappy(duration: 0.22)) {
            if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
                displayedMonth = next
            }
        }
        FeedbackService.shared.gentleTap()
    }
}
