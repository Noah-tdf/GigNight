import Foundation
import SwiftData
import UserNotifications

enum ReminderOption: Int, CaseIterable, Identifiable {
    case none = 0
    case hour = 60
    case threeHours = 180
    case day = 1440
    case week = 10080

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .none: "No reminder"
        case .hour: "1 hour before"
        case .threeHours: "3 hours before"
        case .day: "1 day before"
        case .week: "1 week before"
        }
    }
}

@MainActor
enum ReminderService {
    /// Schedules (or clears) the local notification for an event so it always matches the event's current state.
    static func sync(_ event: Event) async {
        let id = event.id.uuidString
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard event.reminderMinutes > 0, event.status != .attended else { return }
        let fireDate = event.date.addingTimeInterval(TimeInterval(-event.reminderMinutes * 60))
        guard fireDate > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = event.daysAwayAt(fireDate) == 0 ? "Tonight: \(event.displayName)" : event.displayName
        content.body = reminderBody(for: event)
        content.sound = .default

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func cancel(_ event: Event) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [event.id.uuidString])
    }

    private static func reminderBody(for event: Event) -> String {
        let venue = event.venue?.name ?? "the venue"
        let when = event.date.formatted(.dateTime.weekday(.wide).hour().minute())
        let ticketHint = event.status == .ticketsBought ? " Don't forget your ticket." : " Still need tickets?"
        return "\(venue), \(when).\(ticketHint)"
    }
}

@MainActor
enum EventActions {
    static func delete(_ event: Event, in context: ModelContext) {
        ReminderService.cancel(event)
        context.delete(event)
        try? context.save()
    }
}

private extension Event {
    func daysAwayAt(_ reference: Date) -> Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: reference), to: cal.startOfDay(for: date)).day ?? 0
    }
}
