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

    func testSnoozeTaskExtendsDueDate() {
        let pastDue = Date().addingTimeInterval(-600)
        let task = ReminderTask(title: "Nộp báo cáo", dueDate: pastDue)
        store.saveTasks([task], reloadWidgets: false)

        let updated = store.snoozeTask(id: task.id, minutes: 15)
        XCTAssertNotNil(updated)
        XCTAssertGreaterThan(updated!.dueDate, Date().addingTimeInterval(14 * 60))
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
        XCTAssertEqual(DeepLink(url: DeepLink.note(noteID).url), .note(noteID))
        XCTAssertEqual(DeepLink(url: DeepLink.task(taskID).url), .task(taskID))
    }

    func testCountdownFormatting() {
        let now = Date()
        let futureTask = ReminderTask(title: "Future", dueDate: now.addingTimeInterval(3 * 3600 + 25 * 60))
        XCTAssertTrue(futureTask.formattedCountdown(from: now).hasPrefix("Còn 3g 25p"))

        let overdueTask = ReminderTask(title: "Past", dueDate: now.addingTimeInterval(-12 * 60 - 5))
        XCTAssertTrue(overdueTask.formattedCountdown(from: now).hasPrefix("Quá hạn 12p"))
    }
}
