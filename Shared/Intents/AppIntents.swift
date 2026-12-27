import Foundation
import AppIntents

@available(iOS 17.0, *)
struct ToggleTaskCompletionIntent: AppIntent {
    static var title: LocalizedStringResource = "Đánh dấu hoàn thành nhắc việc"
    static var description = IntentDescription("Đánh dấu hoàn thành hoặc bỏ đánh dấu nhắc việc ngay trên tiện ích màn hình chính.")

    @Parameter(title: "Mã công việc")
    var taskID: String

    init() {}

    init(taskID: String) {
        self.taskID = taskID
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: taskID) else { return .result() }
        let result = AppGroupStore.shared.toggleTaskCompletion(id: uuid)

        if let updated = result.updatedTask {
            if updated.isCompleted {
                NotificationManager.shared.cancelNotifications(for: updated.id)
            } else {
                NotificationManager.shared.scheduleNotifications(for: updated)
            }
        }
        if let spawned = result.spawnedNext {
            NotificationManager.shared.scheduleNotifications(for: spawned)
        }

        return .result()
    }
}

@available(iOS 17.0, *)
struct SnoozeTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Báo lại nhắc việc"
    static var description = IntentDescription("Dời hạn nhắc việc thêm một khoảng thời gian từ tiện ích màn hình chính.")

    @Parameter(title: "Mã công việc")
    var taskID: String

    @Parameter(title: "Số phút")
    var minutes: Int

    init() {}

    init(taskID: String, minutes: Int = 15) {
        self.taskID = taskID
        self.minutes = minutes
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: taskID) else { return .result() }
        if let updated = AppGroupStore.shared.snoozeTask(id: uuid, minutes: minutes) {
            NotificationManager.shared.scheduleNotifications(for: updated)
        }
        return .result()
    }
}

@available(iOS 17.0, *)
struct CyclePinnedNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Chuyển ghi chú ghim"
    static var description = IntentDescription("Lật sang ghi chú dính tiếp theo hoặc trước đó ngay trên tiện ích màn hình chính.")

    @Parameter(title: "Hướng")
    var delta: Int

    init() {}

    init(delta: Int) {
        self.delta = delta
    }

    func perform() async throws -> some IntentResult {
        AppGroupStore.shared.cycleWidgetPinnedNote(delta: delta)
        return .result()
    }
}

@available(iOS 17.0, *)
struct QuickAddNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Ghi chú nhanh trên Nhắc Việc"
    static var description = IntentDescription("Tạo nhanh một ghi chú mới và ghim lên màn hình chính qua phím tắt hoặc trợ lý giọng nói.")

    @Parameter(title: "Nội dung ghi chú")
    var content: String

    init() {}

    init(content: String) {
        self.content = content
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .result(dialog: "Nội dung ghi chú đang trống.")
        }

        var notes = AppGroupStore.shared.loadNotes()
        let newNote = StickyNote(
            title: "",
            content: trimmed,
            color: .sunshine,
            isPinnedToWidget: true,
            pinOrder: 0
        )
        for index in notes.indices where notes[index].isPinnedToWidget {
            notes[index].pinOrder += 1
        }
        notes.insert(newNote, at: 0)
        AppGroupStore.shared.saveNotes(notes)
        AppGroupStore.shared.selectedWidgetNoteIndex = 0

        return .result(dialog: "Đã lưu và ghim ghi chú lên màn hình chính.")
    }
}
