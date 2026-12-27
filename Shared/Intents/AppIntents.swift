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
struct ToggleSharedListItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Đánh dấu mục trong danh sách chia sẻ"
    static var description = IntentDescription("Đánh dấu hoàn thành món đồ trong danh sách dùng chung ngay trên màn hình chính.")

    @Parameter(title: "Mã danh sách")
    var listID: String

    @Parameter(title: "Mã mục")
    var itemID: String

    init() {}

    init(listID: String, itemID: String) {
        self.listID = listID
        self.itemID = itemID
    }

    func perform() async throws -> some IntentResult {
        guard let lUUID = UUID(uuidString: listID), let iUUID = UUID(uuidString: itemID) else {
            return .result()
        }
        AppGroupStore.shared.toggleSharedListItem(listID: lUUID, itemID: iUUID)
        return .result()
    }
}

@available(iOS 17.0, *)
struct TogglePlanStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Đánh dấu hoàn thành bước kế hoạch"
    static var description = IntentDescription("Đánh dấu xong một bước trong kế hoạch ngay trên tiện ích màn hình chính.")

    @Parameter(title: "Mã kế hoạch")
    var planID: String

    @Parameter(title: "Mã bước")
    var stepID: String

    init() {}

    init(planID: String, stepID: String) {
        self.planID = planID
        self.stepID = stepID
    }

    func perform() async throws -> some IntentResult {
        guard let pUUID = UUID(uuidString: planID), let sUUID = UUID(uuidString: stepID) else {
            return .result()
        }
        _ = AppGroupStore.shared.togglePlanStepCompletion(planID: pUUID, stepID: sUUID)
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

/// Assignable to iPhone Action Button to open Voice Quick Capture immediately (iOS 17+).
@available(iOS 17.0, *)
struct VoiceQuickTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Ghi chú giọng nói trên Nhắc Việc"
    static var description = IntentDescription("Mở nhanh ô ghi âm giọng nói tiếng Việt để tự động biến thành nhắc việc (hỗ trợ Nút Tác vụ iPhone).")
    static var openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        AppGroupStore.shared.setPendingVoiceCapture(true)
        return .result()
    }
}
