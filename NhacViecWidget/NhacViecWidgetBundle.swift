import WidgetKit
import SwiftUI

@main
struct NhacViecWidgetBundle: WidgetBundle {
    var body: some Widget {
        TaskReminderWidget()
        StickyNoteWidget()
        SmartNextTaskWidget()
        MilestoneCountdownWidget()
        SharedListWidget()
        DeadlineCountdownWidget()
        #if canImport(ActivityKit)
        DeadlineLiveActivity()
        #endif
    }
}
