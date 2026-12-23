import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct AppPreferences: Codable, Equatable {
    var defaultSound: AlarmSoundOption = .gentleChime
    var defaultSnoozeMinutes: Int = 10
    var defaultAdvanceAlerts: [AdvanceReminder] = [.fifteenMinutes, .oneHour]
    var defaultTimeSensitive: Bool = true
    var autoStartLiveActivity: Bool = true
}

final class AppGroupStore {
    static let appGroupID = "group.com.tiendunghp.nhacviec"
    static let shared = AppGroupStore()

    private let baseDirectory: URL
    private let defaults: UserDefaults
    private let queue = DispatchQueue(label: "com.tiendunghp.nhacviec.store", qos: .userInitiated)
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private let selectedNoteIndexKey = "widget_selected_pinned_note_index"
    private let seededFlagKey = "did_seed_initial_content_v1"

    init(directory: URL? = nil, defaults: UserDefaults? = nil) {
        if let directory {
            self.baseDirectory = directory
        } else if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) {
            self.baseDirectory = groupURL
        } else {
            self.baseDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
        }

        self.defaults = defaults ?? UserDefaults(suiteName: Self.appGroupID) ?? .standard

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec

        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }

    private var tasksURL: URL { baseDirectory.appendingPathComponent("tasks.json") }
    private var notesURL: URL { baseDirectory.appendingPathComponent("notes.json") }
    private var prefsURL: URL { baseDirectory.appendingPathComponent("preferences.json") }

    // MARK: - Seed initial sample data on first run

    func seedIfNeeded() {
        guard !defaults.bool(forKey: seededFlagKey) else { return }
        if !FileManager.default.fileExists(atPath: tasksURL.path) {
            saveTasks(Self.sampleTasks(), reloadWidgets: false)
        }
        if !FileManager.default.fileExists(atPath: notesURL.path) {
            saveNotes(Self.sampleNotes(), reloadWidgets: false)
        }
        defaults.set(true, forKey: seededFlagKey)
        reloadWidgets()
    }

    // MARK: - Tasks

    func loadTasks() -> [ReminderTask] {
        queue.sync {
            guard let data = try? Data(contentsOf: tasksURL),
                  let tasks = try? decoder.decode([ReminderTask].self, from: data) else {
                return []
            }
            return tasks
        }
    }

    func saveTasks(_ tasks: [ReminderTask], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(tasks) {
                try? data.write(to: tasksURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    @discardableResult
    func toggleTaskCompletion(id: UUID) -> (updatedTask: ReminderTask?, spawnedNext: ReminderTask?) {
        var tasks = loadTasks()
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return (nil, nil) }

        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        tasks[idx].updatedAt = Date()
        let updated = tasks[idx]

        var spawnedNext: ReminderTask?
        if updated.isCompleted, let nextDue = updated.repeatRule.nextDate(after: updated.dueDate) {
            let nextTask = ReminderTask(
                title: updated.title,
                notes: updated.notes,
                dueDate: nextDue,
                isCompleted: false,
                priority: updated.priority,
                repeatRule: updated.repeatRule,
                advanceAlerts: updated.advanceAlerts,
                alarmSound: updated.alarmSound,
                isTimeSensitive: updated.isTimeSensitive,
                snoozeMinutes: updated.snoozeMinutes,
                tags: updated.tags
            )
            tasks.append(nextTask)
            spawnedNext = nextTask
        }

        saveTasks(tasks)
        return (updated, spawnedNext)
    }

    @discardableResult
    func snoozeTask(id: UUID, minutes: Int) -> ReminderTask? {
        var tasks = loadTasks()
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return nil }
        let baseDate = max(Date(), tasks[idx].dueDate)
        tasks[idx].dueDate = baseDate.addingTimeInterval(TimeInterval(minutes * 60))
        tasks[idx].isCompleted = false
        tasks[idx].updatedAt = Date()
        let updated = tasks[idx]
        saveTasks(tasks)
        return updated
    }

    // MARK: - Sticky Notes

    func loadNotes() -> [StickyNote] {
        queue.sync {
            guard let data = try? Data(contentsOf: notesURL),
                  let notes = try? decoder.decode([StickyNote].self, from: data) else {
                return []
            }
            return notes
        }
    }

    func saveNotes(_ notes: [StickyNote], reloadWidgets shouldReload: Bool = true) {
        queue.sync {
            if let data = try? encoder.encode(notes) {
                try? data.write(to: notesURL, options: [.atomic])
            }
        }
        if shouldReload {
            reloadWidgets()
        }
    }

    func pinnedNotes() -> [StickyNote] {
        loadNotes()
            .filter(\.isPinnedToWidget)
            .sorted {
                if $0.pinOrder != $1.pinOrder { return $0.pinOrder < $1.pinOrder }
                return $0.updatedAt > $1.updatedAt
            }
    }

    var selectedWidgetNoteIndex: Int {
        get { defaults.integer(forKey: selectedNoteIndexKey) }
        set {
            defaults.set(newValue, forKey: selectedNoteIndexKey)
            reloadWidgets()
        }
    }

    func cycleWidgetPinnedNote(delta: Int) {
        let pinned = pinnedNotes()
        guard !pinned.isEmpty else {
            selectedWidgetNoteIndex = 0
            return
        }
        let current = selectedWidgetNoteIndex
        let next = (current + delta + pinned.count) % pinned.count
        selectedWidgetNoteIndex = next
    }

    // MARK: - Preferences

    func loadPreferences() -> AppPreferences {
        queue.sync {
            guard let data = try? Data(contentsOf: prefsURL),
                  let prefs = try? decoder.decode(AppPreferences.self, from: data) else {
                return AppPreferences()
            }
            return prefs
        }
    }

    func savePreferences(_ prefs: AppPreferences) {
        queue.sync {
            if let data = try? encoder.encode(prefs) {
                try? data.write(to: prefsURL, options: [.atomic])
            }
        }
    }

    // MARK: - Widget Sync

    func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - Default Vietnamese Sample Data

    static func sampleTasks(now: Date = Date()) -> [ReminderTask] {
        let cal = Calendar.current
        let in45Min = now.addingTimeInterval(45 * 60)
        let in3Hours = now.addingTimeInterval(3 * 3600)
        let tomorrowMorning = cal.date(bySettingHour: 9, minute: 0, second: 0, of: cal.date(byAdding: .day, value: 1, to: now) ?? now) ?? now.addingTimeInterval(86400)
        let in3Days = cal.date(bySettingHour: 17, minute: 0, second: 0, of: cal.date(byAdding: .day, value: 3, to: now) ?? now) ?? now.addingTimeInterval(3 * 86400)

        return [
            ReminderTask(
                title: "Nộp báo cáo tuần cho sếp",
                notes: "Đính kèm bảng số liệu KPI tháng 12 và slide tóm tắt tiến độ.",
                dueDate: in45Min,
                priority: .urgent,
                repeatRule: .weekly,
                advanceAlerts: [.fifteenMinutes, .oneHour],
                alarmSound: .urgentPulse,
                isTimeSensitive: true,
                snoozeMinutes: 5,
                tags: ["Công việc", "Gấp"]
            ),
            ReminderTask(
                title: "Thanh toán hóa đơn điện & Internet",
                notes: "Kiểm tra app ngân hàng trước 18:00 để tránh trễ hạn.",
                dueDate: in3Hours,
                priority: .high,
                repeatRule: .monthly,
                advanceAlerts: [.oneHour, .oneDay],
                alarmSound: .crystalBell,
                isTimeSensitive: true,
                snoozeMinutes: 15,
                tags: ["Cá nhân", "Hóa đơn"]
            ),
            ReminderTask(
                title: "Họp nhóm chốt tính năng iOS mới",
                notes: "Chuẩn bị demo Widget màn hình chính và chuông báo hạn.",
                dueDate: tomorrowMorning,
                priority: .medium,
                repeatRule: .none,
                advanceAlerts: [.fifteenMinutes, .oneHour],
                alarmSound: .morningMarimba,
                isTimeSensitive: false,
                snoozeMinutes: 10,
                tags: ["Công việc"]
            ),
            ReminderTask(
                title: "Uống vitamin & tập thể dục 30 phút",
                notes: "Nhắc lặp lại mỗi ngày.",
                dueDate: in3Days,
                priority: .low,
                repeatRule: .daily,
                advanceAlerts: [.fifteenMinutes],
                alarmSound: .gentleChime,
                isTimeSensitive: false,
                snoozeMinutes: 10,
                tags: ["Sức khỏe"]
            )
        ]
    }

    static func sampleNotes(now: Date = Date()) -> [StickyNote] {
        [
            StickyNote(
                title: "Việc cần nhớ hôm nay",
                content: "• Gọi anh Minh chốt lịch thứ 5\n• Mua cà phê hạt & sữa tươi\n• Gửi file hợp đồng bản PDF",
                color: .sunshine,
                isPinnedToWidget: true,
                pinOrder: 0,
                createdAt: now.addingTimeInterval(-3600),
                updatedAt: now.addingTimeInterval(-1200)
            ),
            StickyNote(
                title: "Ý tưởng nhanh",
                content: "Thiết kế giao diện tối giản, mở app là viết ghi chú được ngay không cần bấm nhiều bước.",
                color: .mint,
                isPinnedToWidget: true,
                pinOrder: 1,
                createdAt: now.addingTimeInterval(-7200),
                updatedAt: now.addingTimeInterval(-3000)
            ),
            StickyNote(
                title: "Danh sách đi siêu thị",
                content: "• Trứng gà ta\n• Rau cải xanh, cà chua\n• Ức gà & yến mạch",
                color: .peach,
                isPinnedToWidget: true,
                pinOrder: 2,
                createdAt: now.addingTimeInterval(-10800),
                updatedAt: now.addingTimeInterval(-5400)
            )
        ]
    }
}
