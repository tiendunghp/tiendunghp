import XCTest
@testable import NhacViec

final class NhacViecTests: XCTestCase {
    private var tempDir: URL!
    private var store: AppGroupStore!

    override func setUp() {
        super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("NhacViecTests_\(UUID().uuidString)", isDirectory: true)
        let suiteName = "test.nhacviec.\(UUID().uuidString)"
        store = AppGroupStore(directory: tempDir, defaults: UserDefaults(suiteName: suiteName))
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    func testRepeatRuleNextDates() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 7 * 3600)!
        let base = cal.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 9, minute: 0))!

        XCTAssertNil(RepeatRule.none.nextDate(after: base, calendar: cal))

        let nextDay = RepeatRule.daily.nextDate(after: base, calendar: cal)
        XCTAssertEqual(cal.component(.day, from: nextDay!), 22)

        let nextWeek = RepeatRule.weekly.nextDate(after: base, calendar: cal)
        XCTAssertEqual(cal.component(.day, from: nextWeek!), 28)

        let nextMonth = RepeatRule.monthly.nextDate(after: base, calendar: cal)
        XCTAssertEqual(cal.component(.month, from: nextMonth!), 1)
        XCTAssertEqual(cal.component(.year, from: nextMonth!), 2027)
    }

    func testToggleRepeatingTaskSpawnsNextOccurrence() {
        let due = Date().addingTimeInterval(3600)
        let task = ReminderTask(
            title: "Uống nước",
            dueDate: due,
            priority: .medium,
            repeatRule: .daily
        )
        store.saveTasks([task], reloadWidgets: false)

        let result = store.toggleTaskCompletion(id: task.id)
        XCTAssertEqual(result.updatedTask?.isCompleted, true)
        XCTAssertNotNil(result.spawnedNext)
        XCTAssertEqual(result.spawnedNext?.isCompleted, false)
        XCTAssertEqual(store.loadTasks().count, 2)
    }

    func testSnoozeTaskExtendsDueDateAndIncrementsCounter() {
        let pastDue = Date().addingTimeInterval(-600)
        let task = ReminderTask(title: "Nộp báo cáo", dueDate: pastDue)
        store.saveTasks([task], reloadWidgets: false)

        let updated = store.snoozeTask(id: task.id, minutes: 15)
        XCTAssertNotNil(updated)
        XCTAssertGreaterThan(updated!.dueDate, Date().addingTimeInterval(14 * 60))
        XCTAssertEqual(updated!.snoozeCount, 1)
    }

    func testCyclePinnedNotesWrapsAround() {
        let notes = [
            StickyNote(title: "Ghi chú 1", content: "A", isPinnedToWidget: true, pinOrder: 0),
            StickyNote(title: "Ghi chú 2", content: "B", isPinnedToWidget: true, pinOrder: 1),
            StickyNote(title: "Ghi chú 3", content: "C", isPinnedToWidget: false, pinOrder: 2)
        ]
        store.saveNotes(notes, reloadWidgets: false)
        XCTAssertEqual(store.pinnedNotes().count, 2)
        XCTAssertEqual(store.selectedWidgetNoteIndex, 0)

        store.cycleWidgetPinnedNote(delta: 1)
        XCTAssertEqual(store.selectedWidgetNoteIndex, 1)

        store.cycleWidgetPinnedNote(delta: 1)
        XCTAssertEqual(store.selectedWidgetNoteIndex, 0)

        store.cycleWidgetPinnedNote(delta: -1)
        XCTAssertEqual(store.selectedWidgetNoteIndex, 1)
    }

    func testDeepLinkRoundTrip() {
        let noteID = UUID()
        let taskID = UUID()

        XCTAssertEqual(DeepLink(url: DeepLink.quickNote.url), .quickNote)
        XCTAssertEqual(DeepLink(url: DeepLink.quickTask.url), .quickTask)
        XCTAssertEqual(DeepLink(url: DeepLink.voiceCapture.url), .voiceCapture)
        XCTAssertEqual(DeepLink(url: DeepLink.note(noteID).url), .note(noteID))
        XCTAssertEqual(DeepLink(url: DeepLink.task(taskID).url), .task(taskID))
        XCTAssertEqual(DeepLink(url: DeepLink.microStart(taskID).url), .microStart(taskID))
    }

    func testCountdownFormatting() {
        let now = Date()
        let futureTask = ReminderTask(title: "Future", dueDate: now.addingTimeInterval(3 * 3600 + 25 * 60))
        XCTAssertTrue(futureTask.formattedCountdown(from: now).hasPrefix("Còn 3g 25p"))

        let overdueTask = ReminderTask(title: "Past", dueDate: now.addingTimeInterval(-12 * 60 - 5))
        XCTAssertTrue(overdueTask.formattedCountdown(from: now).hasPrefix("Quá hạn 12p"))
    }

    func testVietnameseNLPParserDetectsTimeRecurrenceAndTriggers() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 7 * 3600)!
        let ref = cal.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 10, minute: 0))!

        let callMom = VietnameseNLPParser.parse("Gọi cho mẹ 8h tối mai", referenceDate: ref, calendar: cal)
        XCTAssertEqual(cal.component(.day, from: callMom.dueDate), 28)
        XCTAssertEqual(cal.component(.hour, from: callMom.dueDate), 20)
        XCTAssertEqual(callMom.energyLevel, .quick)

        let elecBill = VietnameseNLPParser.parse("Đóng tiền điện mùng 5 hàng tháng", referenceDate: ref, calendar: cal)
        XCTAssertEqual(elecBill.repeatRule, .monthly)
        XCTAssertEqual(cal.component(.day, from: elecBill.dueDate), 5)

        let airpodsTask = VietnameseNLPParser.parse("Nghe podcast tiếng Anh khi đeo tai nghe", referenceDate: ref, calendar: cal)
        XCTAssertEqual(airpodsTask.contextTrigger, .airpodsConnected)

        let homeTask = VietnameseNLPParser.parse("Tưới cây khi về đến nhà", referenceDate: ref, calendar: cal)
        XCTAssertEqual(homeTask.contextTrigger, .arrivingHome)
    }

    func testSmartTaskBreakdownGeneratesMicroSteps() {
        let slideTask = ReminderTask(title: "Làm slide thuyết trình quý 1", dueDate: Date().addingTimeInterval(7200))
        let steps = SmartTaskBreakdownEngine.generateSteps(for: slideTask)
        XCTAssertGreaterThanOrEqual(steps.count, 4)
        XCTAssertTrue(steps.allSatisfy { $0.estimatedMinutes <= 15 })
    }

    func testThemesAndSharedListsPersistence() {
        XCTAssertEqual(AppThemePreset.allCases.count, 9)
        let list = SharedList(
            title: "Đi siêu thị",
            items: [
                SharedListItem(title: "Trứng", isChecked: false),
                SharedListItem(title: "Sữa", isChecked: false)
            ]
        )
        store.saveSharedLists([list], reloadWidgets: false)
        store.toggleSharedListItem(listID: list.id, itemID: list.items[0].id)
        let loaded = store.loadSharedLists().first
        XCTAssertEqual(loaded?.completedCount, 1)
        XCTAssertEqual(loaded?.progress, 0.5)
    }

    func testReceiptOCRParsingExtractsAmountAndDate() {
        let res = ReceiptOCRService.parseRecognizedLines([
            "TỔNG CÔNG TY ĐIỆN LỰC EVN",
            "Tổng số tiền thanh toán: 685.000 đ",
            "Hạn thanh toán: 05/01/2027"
        ])
        XCTAssertTrue(res.suggestedTitle.contains("685.000"))
        XCTAssertNotNil(res.detectedDueDate)
    }

    func testLiquidGlassAndAppearanceThemePersistence() {
        XCTAssertEqual(AppAppearanceMode.allCases.count, 3)
        XCTAssertEqual(GlassMaterialStyle.allCases.count, 4)

        var prefs = store.loadPreferences()
        prefs.theme.appearanceMode = .dark
        prefs.theme.enableLiquidGlass = true
        prefs.theme.glassStyle = .crystal
        prefs.theme.glassTintStrength = 0.35
        prefs.theme.glassHighlightIntensity = 0.88
        prefs.theme.glassShadowDepth = 0.62
        store.savePreferences(prefs)

        let reloaded = store.loadPreferences()
        XCTAssertEqual(reloaded.theme.appearanceMode, .dark)
        XCTAssertEqual(reloaded.theme.enableLiquidGlass, true)
        XCTAssertEqual(reloaded.theme.glassStyle, .crystal)
        XCTAssertEqual(reloaded.theme.glassTintStrength, 0.35, accuracy: 0.001)
        XCTAssertEqual(reloaded.theme.glassHighlightIntensity, 0.88, accuracy: 0.001)
        XCTAssertEqual(reloaded.theme.glassShadowDepth, 0.62, accuracy: 0.001)
    }

    func testActionPlanStageGatingAndBlockers() {
        let flightID = UUID()
        let hotelID = UUID()
        let plan = ActionPlan(
            title: "Chuyến đi gia đình",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1", steps: [
                    PlanStep(id: flightID, title: "Đặt vé máy bay", estimatedMinutes: 15),
                    PlanStep(id: hotelID, title: "Đặt phòng khách sạn", estimatedMinutes: 20, dependsOnStepID: flightID)
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2", steps: [
                    PlanStep(title: "Chuẩn bị hành lý", estimatedMinutes: 15)
                ])
            ]
        )
        store.savePlans([plan], reloadWidgets: false)

        // Stage 2 is locked initially; hotel is blocked by flight
        XCTAssertEqual(plan.activeStageIndex, 0)
        XCTAssertFalse(plan.isStageUnlocked(1))
        let blockedAttempt = store.togglePlanStepCompletion(planID: plan.id, stepID: hotelID, reloadWidgets: false)
        XCTAssertEqual(blockedAttempt.blockedByTitle, "Đặt vé máy bay")

        // Complete flight -> unblocks hotel
        let step1 = store.togglePlanStepCompletion(planID: plan.id, stepID: flightID, reloadWidgets: false)
        XCTAssertNil(step1.blockedByTitle)
        XCTAssertNil(step1.unlockedStageTitle)

        // Complete hotel -> finishes Stage 1 & unlocks Stage 2!
        let step2 = store.togglePlanStepCompletion(planID: plan.id, stepID: hotelID, reloadWidgets: false)
        XCTAssertEqual(step2.unlockedStageTitle, "Chặng 2")
        XCTAssertEqual(step2.updatedPlan?.activeStageIndex, 1)
        XCTAssertTrue(step2.updatedPlan?.isStageUnlocked(1) ?? false)
    }

    func testActionPlanHealthSmartRescheduleAndMinimumViableDay() {
        let past = Date().addingTimeInterval(-5 * 86400)
        var plan = ActionPlan(
            title: "Đọc sách mỗi ngày",
            createdAt: Date().addingTimeInterval(-10 * 86400),
            targetEndDate: Date().addingTimeInterval(10 * 86400),
            dailyNormalMinutes: 30,
            minimumViableMinutes: 5,
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1", steps: [
                    PlanStep(title: "Đọc chương 1", estimatedMinutes: 30, scheduledDate: past),
                    PlanStep(title: "Đọc chương 2", estimatedMinutes: 30, scheduledDate: past),
                    PlanStep(title: "Đọc chương 3", estimatedMinutes: 30, scheduledDate: past)
                ])
            ]
        )

        XCTAssertEqual(plan.planHealth(), .atRisk)
        let moved = plan.smartReschedule(from: Date())
        XCTAssertEqual(moved, 3)
        XCTAssertEqual(plan.overdueStepsCount(), 0)

        XCTAssertTrue(plan.logMinimumViableDay(on: Date()))
        XCTAssertTrue(plan.hasLoggedMinimumViableDay(on: Date()))
    }

    func testAIPlanGeneratorAndAutoFeedBidirectionalSync() {
        let plan = VietnameseAIPlanGenerator.generate(from: "Tôi muốn chạy bộ được 5km trong 6 tuần tới")
        XCTAssertGreaterThanOrEqual(plan.stages.count, 4)
        XCTAssertEqual(PlanBlueprintsCatalog.all.count, 5)

        store.savePlans([plan], reloadWidgets: false)
        let fed = store.autoFeedPlanStepsIntoToday(reloadWidgets: false)
        XCTAssertGreaterThanOrEqual(fed, 1)

        let fedTask = store.loadTasks().first(where: { $0.linkedPlanID == plan.id })
        XCTAssertNotNil(fedTask)

        // Checking off the fed task in Today syncs back to ActionPlan step!
        _ = store.toggleTaskCompletion(id: fedTask!.id)
        let updatedPlan = store.loadPlans().first(where: { $0.id == plan.id })
        XCTAssertEqual(updatedPlan?.completedStepsCount, 1)
    }

    func testCleanSlateStartupDoesNotAutoGenerateSampleData() {
        store.seedIfNeeded()
        XCTAssertTrue(store.loadTasks().isEmpty)
        XCTAssertTrue(store.loadNotes().isEmpty)
        XCTAssertTrue(store.loadPlans().isEmpty)
        XCTAssertTrue(store.loadSharedLists().isEmpty)
    }

    func testRecentLTDSuggestionsPersistenceAndRemoval() {
        XCTAssertTrue(store.loadRecentSuggestions().isEmpty)

        store.addRecentSuggestion("Gọi cho mẹ 8h tối mai")
        store.addRecentSuggestion("Đóng tiền điện mùng 5 hàng tháng")
        store.addRecentSuggestion("gọi cho mẹ 8h tối mai") // duplicate case-insensitive moves to top

        let loaded = store.loadRecentSuggestions()
        XCTAssertEqual(loaded.count, 2)
        XCTAssertEqual(loaded.first, "gọi cho mẹ 8h tối mai")

        store.removeRecentSuggestion("gọi cho mẹ 8h tối mai")
        XCTAssertEqual(store.loadRecentSuggestions(), ["Đóng tiền điện mùng 5 hàng tháng"])
    }
}
