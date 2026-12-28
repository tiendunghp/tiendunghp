import SwiftUI
import UserNotifications

final class NhacViecAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var onDeepLink: ((URL) -> Void)?
    var onDataChanged: (() -> Void)?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        NotificationManager.shared.configureCategories()
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge, .list]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let taskID = (userInfo["taskID"] as? String).flatMap(UUID.init(uuidString:))

        switch response.actionIdentifier {
        case NotificationManager.actionComplete:
            if let taskID {
                let result = AppGroupStore.shared.toggleTaskCompletion(id: taskID)
                NotificationManager.shared.cancelNotifications(for: taskID)
                if let next = result.spawnedNext {
                    NotificationManager.shared.scheduleNotifications(for: next)
                }
                await MainActor.run { self.onDataChanged?() }
            }

        case NotificationManager.actionSnooze5:
            if let taskID, let updated = AppGroupStore.shared.snoozeTask(id: taskID, minutes: 5) {
                NotificationManager.shared.scheduleNotifications(for: updated)
                await MainActor.run { self.onDataChanged?() }
            }

        case NotificationManager.actionSnooze15:
            if let taskID, let updated = AppGroupStore.shared.snoozeTask(id: taskID, minutes: 15) {
                NotificationManager.shared.scheduleNotifications(for: updated)
                await MainActor.run { self.onDataChanged?() }
            }

        case NotificationManager.actionSnooze60:
            if let taskID, let updated = AppGroupStore.shared.snoozeTask(id: taskID, minutes: 60) {
                NotificationManager.shared.scheduleNotifications(for: updated)
                await MainActor.run { self.onDataChanged?() }
            }

        case UNNotificationDefaultActionIdentifier:
            if let urlStr = userInfo["deepLink"] as? String, let url = URL(string: urlStr) {
                await MainActor.run { self.onDeepLink?(url) }
            }

        default:
            break
        }
    }
}

@main
struct NhacViecApp: App {
    @UIApplicationDelegateAdaptor(NhacViecAppDelegate.self) private var appDelegate
    @StateObject private var viewModel = AppViewModel()
    @Environment(\.scenePhase) private var scenePhase

    private var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    var body: some Scene {
        WindowGroup {
            if isRunningTests {
                Color.clear
            } else {
                MainTabView()
                    .environmentObject(viewModel)
                    .environment(\.locale, Locale(identifier: "vi_VN"))
                    .preferredColorScheme(viewModel.preferences.theme.appearanceMode.colorScheme)
                    .onAppear {
                        appDelegate.onDeepLink = { url in
                            viewModel.handleDeepLink(url)
                        }
                        appDelegate.onDataChanged = {
                            viewModel.reloadFromStore()
                        }
                        Task {
                            _ = await NotificationManager.shared.requestAuthorization()
                            NotificationManager.shared.rescheduleAll(tasks: viewModel.tasks)
                        }
                    }
                    .onOpenURL { url in
                        viewModel.handleDeepLink(url)
                    }
                    .onChange(of: scenePhase) { _, newPhase in
                        if newPhase == .active {
                            viewModel.reloadFromStore()
                            NotificationManager.shared.refreshAuthorizationStatus()
                            AppGroupStore.shared.reloadWidgets()
                            if AppGroupStore.shared.consumePendingVoiceCapture() {
                                viewModel.openInstantVoiceReminder()
                            }
                        } else if newPhase == .inactive || newPhase == .background {
                            AppGroupStore.shared.reloadWidgets()
                        }
                    }
            }
        }
    }
}
