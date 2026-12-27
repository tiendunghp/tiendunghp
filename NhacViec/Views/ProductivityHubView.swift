import SwiftUI

struct ProductivityHubView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @ObservedObject private var calendarService = CalendarGapService.shared
    @ObservedObject private var contextService = ContextTriggerService.shared

    @State private var newItemInputs: [UUID: String] = [:]
    @State private var isShowingNewListAlert: Bool = false
    @State private var newListTitle: String = ""
    @State private var newListMember: String = ""

    private var theme: ThemeConfiguration { viewModel.preferences.theme }
    private var accent: Color { theme.preset.accentColor }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackgroundView(config: theme, customImage: viewModel.customBackgroundImage)

                ScrollView {
                    VStack(spacing: 16) {
                        // 1. Gentle Streak & Top 3 Important Tasks
                        gentleStreakCard

                        // 2. Productivity Rhythm Chart (Nhịp sinh học năng suất)
                        productivityRhythmCard

                        // 3. Calendar Free Time Gaps (Time-blocking tự động)
                        calendarGapsCard

                        // 4. Shared Lists (Gia đình / Cặp đôi / Nhóm bạn)
                        sharedListsCard

                        // 5. Someday / Parking Lot Box (Chờ & Ủ ý tưởng)
                        somedayBoxCard

                        // 6. Contextual Automation (AirPods + Về đến nhà + Focus Mode)
                        contextAutomationCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("Năng suất & Chia sẻ")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Tạo danh sách chia sẻ mới", isPresented: $isShowingNewListAlert) {
                TextField("Tên danh sách (VD: Đồ đi cắm trại)", text: $newListTitle)
                TextField("Người dùng chung (VD: Gia đình)", text: $newListMember)
                Button("Hủy", role: .cancel) {}
                Button("Tạo") {
                    viewModel.createSharedList(title: newListTitle, emoji: "📋", member: newListMember)
                    newListTitle = ""
                    newListMember = ""
                }
            }
            .onAppear {
                calendarService.scanTodayGaps()
                contextService.refreshAudioRoute()
            }
        }
    }

    // MARK: - 1. Gentle Streak (No Pressure + Freeze Days)

    private var gentleStreakCard: some View {
        let streak = viewModel.productivity.streak
        let completedTop = min(viewModel.completedTodayCount, streak.dailyTopGoal)
        let progress = Double(completedTop) / Double(max(1, streak.dailyTopGoal))

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Chuỗi ngày nhẹ nhàng", systemImage: "flame.fill")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "shield.lefthalf.filled")
                    Text("\(streak.freezeDaysAvailable) ngày nghỉ phục hồi")
                }
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.cyan.opacity(0.16), in: Capsule())
                .foregroundStyle(.cyan)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(streak.currentStreak) ngày liên tiếp")
                        .font(.title3.weight(.bold))
                    Text("Kỷ lục: \(streak.longestStreak) ngày • Quên 1 ngày vẫn được bảo vệ, không bị mất chuỗi.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ZStack {
                    Circle()
                        .stroke(Color.gray.opacity(0.2), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(completedTop)/\(streak.dailyTopGoal)")
                        .font(.caption.weight(.bold).monospacedDigit())
                }
                .frame(width: 52, height: 52)
            }
        }
        .padding(15)
        .themedCard(theme)
    }

    // MARK: - 2. Productivity Rhythm Chart

    private var productivityRhythmCard: some View {
        let metrics = viewModel.productivity.timeSlotMetrics()
        let maxVal = max(1, metrics.map { max($0.completedCount, $0.snoozedCount) }.max() ?? 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Nhịp sinh học năng suất", systemImage: "chart.bar.xaxis")
                    .font(.headline)
                    .foregroundStyle(accent)
                Spacer()
                Text("Giờ vàng: \(viewModel.productivity.suggestedOptimalHour)g")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(accent.opacity(0.14), in: Capsule())
                    .foregroundStyle(accent)
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(metrics) { slot in
                    VStack(spacing: 4) {
                        HStack(alignment: .bottom, spacing: 3) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(accent)
                                .frame(width: 12, height: max(6, CGFloat(slot.completedCount) / CGFloat(maxVal) * 76))
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.orange.opacity(0.75))
                                .frame(width: 8, height: max(4, CGFloat(slot.snoozedCount) / CGFloat(maxVal) * 76))
                        }
                        .frame(height: 80, alignment: .bottom)

                        Text(slot.label)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack(spacing: 14) {
                HStack(spacing: 4) {
                    Circle().fill(accent).frame(width: 8, height: 8)
                    Text("Hoàn thành").font(.caption2).foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(Color.orange).frame(width: 8, height: 8)
                    Text("Trì hoãn").font(.caption2).foregroundStyle(.secondary)
                }
            }

            Text(viewModel.productivity.peakProductivityInsight)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(15)
        .themedCard(theme)
    }

    // MARK: - 3. Calendar Free Time Gaps (Time-Blocking)

    private var calendarGapsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Khoảng trống Lịch hôm nay", systemImage: "calendar.badge.clock")
                    .font(.headline)
                Spacer()
                Button(calendarService.isAuthorized ? "Quét lại" : "Kết nối Lịch") {
                    Task {
                        if calendarService.isAuthorized {
                            calendarService.scanTodayGaps()
                        } else {
                            _ = await calendarService.requestAccessAndScan()
                        }
                    }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(accent)
            }

            if calendarService.freeSlots.isEmpty {
                Text("Hôm nay không còn khoảng trống dài nào trước 21:30.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(calendarService.freeSlots.prefix(2)) { slot in
                    let match = calendarService.suggestedTask(for: slot, from: viewModel.tasks)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Bạn rảnh \(slot.durationMinutes) phút (\(slot.formattedRange))")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(accent)
                            if let match {
                                Text("Gợi ý: \(match.title) (~\(match.estimatedMinutes)p)")
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                            } else {
                                Text("Nghỉ ngơi hoặc xử lý nhanh 1 việc dưới 15 phút")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if let match {
                            Button("Làm ngay") {
                                viewModel.startTwoMinuteMicroStart(for: match)
                            }
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(accent, in: Capsule())
                            .foregroundStyle(.white)
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(15)
        .themedCard(theme)
    }

    // MARK: - 4. Micro-Shared Lists

    private var sharedListsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Danh sách chia sẻ (\(viewModel.sharedLists.count))", systemImage: "person.2.fill")
                    .font(.headline)
                Spacer()
                Button("+ Danh sách") {
                    isShowingNewListAlert = true
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(accent)
            }

            ForEach(viewModel.sharedLists) { list in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(list.emoji) \(list.title)")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("\(list.completedCount)/\(list.items.count)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        ShareLink(item: list.shareableText()) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(accent)
                        }
                    }

                    ProgressView(value: list.progress)
                        .tint(accent)

                    ForEach(list.items) { item in
                        HStack(spacing: 8) {
                            Button {
                                viewModel.toggleSharedListItem(listID: list.id, itemID: item.id)
                            } label: {
                                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.isChecked ? .green : accent)
                            }
                            .buttonStyle(.plain)

                            Text(item.title)
                                .font(.caption.weight(.medium))
                                .strikethrough(item.isChecked)
                                .foregroundStyle(item.isChecked ? .secondary : .primary)

                            Spacer()

                            if !item.assignee.isEmpty {
                                Text(item.assignee)
                                    .font(.caption2)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(accent.opacity(0.12), in: Capsule())
                                    .foregroundStyle(accent)
                            }
                        }
                    }

                    HStack(spacing: 6) {
                        TextField(
                            "Thêm món mới...",
                            text: Binding(
                                get: { newItemInputs[list.id] ?? "" },
                                set: { newItemInputs[list.id] = $0 }
                            )
                        )
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color(.systemBackground).opacity(0.8), in: RoundedRectangle(cornerRadius: 8))

                        Button("Thêm") {
                            let val = newItemInputs[list.id] ?? ""
                            viewModel.addSharedListItem(listID: list.id, title: val, assignee: "Dũng")
                            newItemInputs[list.id] = ""
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(accent)
                    }
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(15)
        .themedCard(theme)
    }

    // MARK: - 5. Someday / Parking Lot Box

    private var somedayBoxCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Hộp Chờ & Ủ ý tưởng (\(viewModel.somedayTasks.count))", systemImage: "tray.full.fill")
                    .font(.headline)
                Spacer()
                Text("Nhắc Chủ Nhật")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            if viewModel.somedayTasks.isEmpty {
                Text("Những việc chưa gấp hãy cất vào đây để danh sách hằng ngày nhẹ đầu hơn.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.somedayTasks) { task in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(.subheadline.weight(.semibold))
                            if !task.notes.isEmpty {
                                Text(task.notes)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        Button("Làm tuần này") {
                            viewModel.activateFromSomeday(task)
                        }
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(accent.opacity(0.15), in: Capsule())
                        .foregroundStyle(accent)
                        .buttonStyle(.plain)
                    }
                    .padding(10)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(15)
        .themedCard(theme)
    }

    // MARK: - 6. Context Automation (AirPods + Home Location)

    private var contextAutomationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Tự động nhắc theo ngữ cảnh", systemImage: "sparkles.rectangle.stack.fill")
                .font(.headline)

            HStack {
                Label(
                    contextService.isHeadphonesConnected
                        ? "Đang kết nối: \(contextService.connectedAudioDeviceName ?? "Tai nghe")"
                        : "Tai nghe / AirPods: chưa kết nối",
                    systemImage: "airpodspro"
                )
                .font(.caption)
                Spacer()
                Button("Thử nhắc") {
                    contextService.fireContextualTasks(for: .airpodsConnected)
                    viewModel.showToast("Đã kích hoạt thử nhắc việc đeo tai nghe")
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(accent)
            }

            Divider()

            HStack {
                Label(
                    viewModel.preferences.homeLocation == nil
                        ? "Vị trí nhà: chưa lưu"
                        : "Đã lưu vị trí nhà (bán kính 150m)",
                    systemImage: "location.fill"
                )
                .font(.caption)
                Spacer()
                Button(viewModel.preferences.homeLocation == nil ? "Lưu vị trí nhà" : "Thử về nhà") {
                    if viewModel.preferences.homeLocation == nil {
                        viewModel.saveCurrentHomeLocation()
                    } else {
                        contextService.fireContextualTasks(for: .arrivingHome)
                        viewModel.showToast("Đã kích hoạt thử nhắc việc về đến nhà")
                    }
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(accent)
            }
        }
        .padding(15)
        .themedCard(theme)
    }
}
