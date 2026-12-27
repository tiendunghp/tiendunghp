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
}
