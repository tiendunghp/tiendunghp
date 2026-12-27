import AppIntents

@available(iOS 17.0, *)
struct NhacViecShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: VoiceQuickTaskIntent(),
            phrases: [
                "Ghi chú giọng nói trên \(.applicationName)",
                "Nói nhắc việc bằng \(.applicationName)"
            ],
            shortTitle: "Ghi chú giọng nói",
            systemImageName: "mic.fill"
        )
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

@available(iOS 17.0, *)
enum FocusFilterModeEnum: String, AppEnum {
    case all
    case work
    case personal

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Nhóm việc hiển thị"
    static var caseDisplayRepresentations: [FocusFilterModeEnum: DisplayRepresentation] = [
        .all: "Tất cả (Công việc & Cá nhân)",
        .work: "Chỉ việc Công ty / Làm việc",
        .personal: "Chỉ việc Cá nhân & Gia đình"
    ]
}

/// Integrates directly with iOS Focus Mode (Chế độ Tập trung).
@available(iOS 17.0, *)
struct NhacViecFocusFilterIntent: SetFocusFilterIntent {
    static var title: LocalizedStringResource = "Lọc nhắc việc theo Chế độ Tập trung"
    static var description: IntentDescription? = IntentDescription("Tự động chỉ hiển thị việc Công ty khi Làm việc hoặc việc Cá nhân khi nghỉ ngơi.")

    @Parameter(title: "Nhóm việc hiển thị", default: .work)
    var mode: FocusFilterModeEnum

    var displayRepresentation: DisplayRepresentation {
        switch mode {
        case .all:
            return DisplayRepresentation(title: "Hiện tất cả việc")
        case .work:
            return DisplayRepresentation(title: "Chỉ hiện việc Công ty")
        case .personal:
            return DisplayRepresentation(title: "Chỉ hiện việc Cá nhân")
        }
    }

    init() {}

    func perform() async throws -> some IntentResult {
        var prefs = AppGroupStore.shared.loadPreferences()
        switch mode {
        case .all: prefs.activeFocusCategory = nil
        case .work: prefs.activeFocusCategory = .work
        case .personal: prefs.activeFocusCategory = .personal
        }
        AppGroupStore.shared.savePreferences(prefs)
        return .result()
    }
}
