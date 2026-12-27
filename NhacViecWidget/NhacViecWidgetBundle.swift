import WidgetKit
import SwiftUI

@main
struct NhacViecWidgetBundle: WidgetBundle {
    var body: some Widget {
        TaskReminderWidget()
        StickyNoteWidget()
        PlanProgressWidget()
        PlanMilestonesTimelineWidget()
        SmartNextTaskWidget()
        MilestoneCountdownWidget()
        SharedListWidget()
        DeadlineCountdownWidget()
        #if canImport(ActivityKit)
        DeadlineLiveActivity()
        #endif
    }
}
