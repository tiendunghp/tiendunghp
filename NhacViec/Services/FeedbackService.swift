import Foundation
import UIKit
#if canImport(AudioToolbox)
import AudioToolbox
#endif

@MainActor
final class FeedbackService {
    static let shared = FeedbackService()

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let notificationGenerator = UINotificationFeedbackGenerator()
    private let selectionGenerator = UISelectionFeedbackGenerator()

    private init() {
        lightImpact.prepare()
        mediumImpact.prepare()
        notificationGenerator.prepare()
        selectionGenerator.prepare()
    }

    func taskCompleted() {
        let prefs = AppGroupStore.shared.loadPreferences()
        if prefs.enableHaptics {
            notificationGenerator.notificationOccurred(.success)
        }
        if prefs.enableCompletionSound {
            #if canImport(AudioToolbox)
            AudioServicesPlaySystemSound(1104)
            #endif
        }
    }

    func substepToggled() {
        let prefs = AppGroupStore.shared.loadPreferences()
        if prefs.enableHaptics {
            lightImpact.impactOccurred()
        }
        if prefs.enableCompletionSound {
            #if canImport(AudioToolbox)
            AudioServicesPlaySystemSound(1105)
            #endif
        }
    }

    func gentleTap() {
        let prefs = AppGroupStore.shared.loadPreferences()
        if prefs.enableHaptics {
            selectionGenerator.selectionChanged()
        }
    }

    func warningTap() {
        let prefs = AppGroupStore.shared.loadPreferences()
        if prefs.enableHaptics {
            mediumImpact.impactOccurred()
        }
    }
}
