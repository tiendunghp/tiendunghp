import Foundation
import UserNotifications
#if canImport(AVFoundation)
import AVFoundation
#endif
#if canImport(AudioToolbox)
import AudioToolbox
#endif

final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    static let categoryID = "NHACVIEC_REMINDER_ALARM"
    static let actionComplete = "NHACVIEC_ACTION_COMPLETE"
    static let actionSnooze5 = "NHACVIEC_ACTION_SNOOZE_5"
    static let actionSnooze15 = "NHACVIEC_ACTION_SNOOZE_15"
    static let actionSnooze60 = "NHACVIEC_ACTION_SNOOZE_60"

    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private var audioPlayer: AVAudioPlayer?

    private override init() {
        super.init()
    }

    func configureCategories() {
        let completeAction = UNNotificationAction(
            identifier: Self.actionComplete,
            title: "Đã hoàn thành",
            options: [.authenticationRequired]
        )
        let snooze5Action = UNNotificationAction(
            identifier: Self.actionSnooze5,
            title: "Báo lại 5 phút",
            options: []
        )
        let snooze15Action = UNNotificationAction(
            identifier: Self.actionSnooze15,
            title: "Báo lại 15 phút",
            options: []
        )
        let snooze60Action = UNNotificationAction(
            identifier: Self.actionSnooze60,
            title: "Báo lại 1 giờ",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: Self.categoryID,
            actions: [completeAction, snooze5Action, snooze15Action, snooze60Action],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func refreshAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            refreshAuthorizationStatus()
            return granted
        } catch {
            return false
        }
    }

    // MARK: - Schedule / Cancel Reminders

    func scheduleNotifications(for task: ReminderTask) {
        cancelNotifications(for: task.id)
        guard !task.isCompleted else { return }

        let now = Date()
        let center = UNUserNotificationCenter.current()

        // 1. Advance reminder notifications (15m, 1h, 1 day before deadline)
        for advance in task.advanceAlerts {
            let triggerDate = task.dueDate.addingTimeInterval(-advance.timeInterval)
            guard triggerDate > now else { continue }

            let content = makeContent(
                task: task,
                title: "Sắp đến hạn (\(advance.title.lowercased()))",
                body: task.notes.isEmpty ? task.title : "\(task.title) — \(task.notes)",
                isMainDeadline: false
            )
            let identifier = notificationID(taskID: task.id, suffix: "advance_\(advance.rawValue)")
            let request = makeRequest(identifier: identifier, content: content, fireDate: triggerDate)
            center.add(request)
        }

        // 2. Main deadline alarm notification
        if task.dueDate > now {
            let content = makeContent(
                task: task,
                title: task.isTimeSensitive ? "⏰ ĐẾN HẠN KHẨN CẤP!" : "🔔 Đến hạn nhắc việc",
                body: task.notes.isEmpty ? task.title : "\(task.title)\n\(task.notes)",
                isMainDeadline: true
            )
            let identifier = notificationID(taskID: task.id, suffix: "due")
            let request = makeRequest(identifier: identifier, content: content, fireDate: task.dueDate)
            center.add(request)

            // 3. Follow-up nag alert for urgent/time-sensitive tasks (+5m and +15m after deadline)
            if task.isTimeSensitive {
                for followUpMinutes in [5, 15] {
                    let followUpDate = task.dueDate.addingTimeInterval(TimeInterval(followUpMinutes * 60))
                    let nagContent = makeContent(
                        task: task,
                        title: "⚠️ Quá hạn \(followUpMinutes) phút!",
                        body: "Chưa hoàn thành: \(task.title)",
                        isMainDeadline: true
                    )
                    let nagID = notificationID(taskID: task.id, suffix: "overdue_\(followUpMinutes)")
                    center.add(makeRequest(identifier: nagID, content: nagContent, fireDate: followUpDate))
                }
            }
        }
    }

    func cancelNotifications(for taskID: UUID) {
        var ids = [
            notificationID(taskID: taskID, suffix: "due"),
            notificationID(taskID: taskID, suffix: "overdue_5"),
            notificationID(taskID: taskID, suffix: "overdue_15"),
            notificationID(taskID: taskID, suffix: "snooze")
        ]
        for advance in AdvanceReminder.allCases {
            ids.append(notificationID(taskID: taskID, suffix: "advance_\(advance.rawValue)"))
        }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func scheduleSnoozeNotification(for task: ReminderTask, minutes: Int) {
        let fireDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let content = makeContent(
            task: task,
            title: "⏰ Báo lại sau \(minutes) phút",
            body: task.title,
            isMainDeadline: true
        )
        let id = notificationID(taskID: task.id, suffix: "snooze")
        UNUserNotificationCenter.current().add(makeRequest(identifier: id, content: content, fireDate: fireDate))
    }

    func rescheduleAll(tasks: [ReminderTask]) {
        for task in tasks {
            if task.isCompleted || task.isSomeday {
                cancelNotifications(for: task.id)
            } else {
                scheduleNotifications(for: task)
            }
        }
        scheduleSundaySomedayReview(enabled: AppGroupStore.shared.loadPreferences().sundaySomedayReviewEnabled)
    }

    func scheduleSundaySomedayReview(enabled: Bool) {
        let id = "nhacviec_sunday_someday_review"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "💡 Hộp Chờ & Ủ ý tưởng cuối tuần"
        content.body = "Tuần tới bạn có muốn lôi việc nào trong hộp ủ ý tưởng ra làm không?"
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: AlarmSoundOption.gentleChime.rawValue))

        var comps = DateComponents()
        comps.weekday = 1 // Chủ Nhật
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    func sendImmediateContextNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: AlarmSoundOption.gentleChime.rawValue))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let id = "nhacviec_context_\(UUID().uuidString)"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    // MARK: - Sound Preview

    func previewSound(_ sound: AlarmSoundOption) {
        #if canImport(AVFoundation)
        stopPreview()
        guard let resourceName = sound.resourceName else {
            AudioServicesPlaySystemSound(1007)
            return
        }
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: "wav") else {
            AudioServicesPlaySystemSound(1007)
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            AudioServicesPlaySystemSound(1007)
        }
        #endif
    }

    func stopPreview() {
        #if canImport(AVFoundation)
        audioPlayer?.stop()
        audioPlayer = nil
        #endif
    }

    // MARK: - Helpers

    private func notificationID(taskID: UUID, suffix: String) -> String {
        "nhacviec_\(taskID.uuidString)_\(suffix)"
    }

    private func makeContent(
        task: ReminderTask,
        title: String,
        body: String,
        isMainDeadline: Bool
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = Self.categoryID
        content.userInfo = [
            "taskID": task.id.uuidString,
            "deepLink": DeepLink.task(task.id).url.absoluteString
        ]

        if task.alarmSound == .systemDefault {
            content.sound = .default
        } else {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: task.alarmSound.rawValue))
        }

        if task.isTimeSensitive || (isMainDeadline && task.priority == .urgent) {
            content.interruptionLevel = .timeSensitive
            content.relevanceScore = 1.0
        } else {
            content.interruptionLevel = .active
            content.relevanceScore = 0.7
        }

        return content
    }

    private func makeRequest(
        identifier: String,
        content: UNNotificationContent,
        fireDate: Date
    ) -> UNNotificationRequest {
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}
