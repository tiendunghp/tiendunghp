import AppIntents

@available(iOS 17.0, *)
struct NhacViecShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QuickAddNoteIntent(),
            phrases: [
                "Ghi chú nhanh bằng \(.applicationName)",
                "Tạo ghi chú trên \(.applicationName)"
            ],
            shortTitle: "Ghi chú nhanh",
            systemImageName: "square.and.pencil"
        )
    }
}
