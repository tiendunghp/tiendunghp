import WidgetKit
import SwiftUI

@main
struct NhacViecWidgetBundle: WidgetBundle {
    var body: some Widget {
        StickyNoteWidget()
        TaskReminderWidget()
        DeadlineCountdownWidget()
        #if canImport(ActivityKit)
        DeadlineLiveActivity()
        #endif
    }
}
