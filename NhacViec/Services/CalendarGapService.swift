import Foundation
import EventKit

struct FreeTimeSlot: Identifiable, Equatable {
    let id = UUID()
    let start: Date
    let end: Date

    var durationMinutes: Int {
        max(0, Int(end.timeIntervalSince(start) / 60))
    }

    var formattedRange: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "HH:mm"
        return "\(f.string(from: start))–\(f.string(from: end))"
    }
}

@MainActor
final class CalendarGapService: ObservableObject {
    static let shared = CalendarGapService()

    private let eventStore = EKEventStore()
    @Published var isAuthorized: Bool = false
    @Published var freeSlots: [FreeTimeSlot] = []
    @Published var todayEventCount: Int = 0

    private init() {
        refreshAuthorization()
    }

    func refreshAuthorization() {
        let status = EKEventStore.authorizationStatus(for: .event)
        isAuthorized = (status == .fullAccess)
    }

    func requestAccessAndScan() async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            isAuthorized = granted
            scanTodayGaps()
            return granted
        } catch {
            isAuthorized = false
            scanTodayGaps()
            return false
        }
    }

    func scanTodayGaps(now: Date = Date()) {
        let cal = Calendar.current
        let roundedNow = cal.date(byAdding: .minute, value: 5, to: now) ?? now
        let endOfDay = cal.date(bySettingHour: 21, minute: 30, second: 0, of: now) ?? now.addingTimeInterval(4 * 3600)

        guard roundedNow < endOfDay else {
            freeSlots = []
            todayEventCount = 0
            return
        }

        var busyIntervals: [(Date, Date)] = []

        if isAuthorized {
            let predicate = eventStore.predicateForEvents(withStart: roundedNow, end: endOfDay, calendars: nil)
            let events = eventStore.events(matching: predicate)
                .filter { !$0.isAllDay }
                .sorted { $0.startDate < $1.startDate }
            todayEventCount = events.count
            busyIntervals = events.map { ($0.startDate, $0.endDate) }
        } else {
            todayEventCount = 0
            // Provide smart suggested blocks from current time even before Calendar permission is granted.
            let slot1End = min(endOfDay, roundedNow.addingTimeInterval(30 * 60))
            let slot2Start = min(endOfDay, roundedNow.addingTimeInterval(90 * 60))
            let slot2End = min(endOfDay, slot2Start.addingTimeInterval(45 * 60))
            var fallback: [FreeTimeSlot] = []
            if slot1End.timeIntervalSince(roundedNow) >= 15 * 60 {
                fallback.append(FreeTimeSlot(start: roundedNow, end: slot1End))
            }
            if slot2End.timeIntervalSince(slot2Start) >= 20 * 60 {
                fallback.append(FreeTimeSlot(start: slot2Start, end: slot2End))
            }
            freeSlots = fallback
            return
        }

        // Merge overlapping busy events and extract gaps >= 15 minutes
        var merged: [(Date, Date)] = []
        for interval in busyIntervals {
            if let last = merged.last, interval.0 <= last.1 {
                merged[merged.count - 1].1 = max(last.1, interval.1)
            } else {
                merged.append(interval)
            }
        }

        var gaps: [FreeTimeSlot] = []
        var cursor = roundedNow
        for (busyStart, busyEnd) in merged {
            if busyStart.timeIntervalSince(cursor) >= 15 * 60 {
                gaps.append(FreeTimeSlot(start: cursor, end: busyStart))
            }
            cursor = max(cursor, busyEnd)
        }
        if endOfDay.timeIntervalSince(cursor) >= 15 * 60 {
            gaps.append(FreeTimeSlot(start: cursor, end: min(endOfDay, cursor.addingTimeInterval(60 * 60))))
        }

        freeSlots = Array(gaps.prefix(4))
    }

    func suggestedTask(for slot: FreeTimeSlot, from tasks: [ReminderTask]) -> ReminderTask? {
        tasks
            .filter { !$0.isCompleted && !$0.isSomeday && $0.estimatedMinutes <= max(slot.durationMinutes, 10) }
            .sorted { lhs, rhs in
                if lhs.priority.sortWeight != rhs.priority.sortWeight {
                    return lhs.priority.sortWeight > rhs.priority.sortWeight
                }
                return lhs.dueDate < rhs.dueDate
            }
            .first
    }
}
