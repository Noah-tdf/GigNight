import EventKit
import EventKitUI
import SwiftUI

/// Apple's system "add event" sheet. On iOS 17+ it runs out of process, so no calendar permission is needed.
struct CalendarEventSheet: UIViewControllerRepresentable {
    let event: Event
    let onFinish: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let calendarEvent = EKEvent(eventStore: store)
        calendarEvent.title = event.subtitle.map { "\(event.displayName) — \($0)" } ?? event.displayName
        calendarEvent.startDate = event.date
        calendarEvent.endDate = event.date.addingTimeInterval(3 * 60 * 60)
        calendarEvent.location = event.venue.map { [$0.name, $0.fullAddress].filter { !$0.isEmpty }.joined(separator: ", ") }

        var notes: [String] = []
        let seat = [("Section", event.section), ("Row", event.row), ("Seat", event.seat)]
            .filter { !$0.1.isEmpty }
            .map { "\($0.0) \($0.1)" }
        if !seat.isEmpty { notes.append(seat.joined(separator: " · ")) }
        if !event.companions.isEmpty { notes.append("With " + event.companions.joined(separator: ", ")) }
        calendarEvent.notes = notes.isEmpty ? nil : notes.joined(separator: "\n")

        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = calendarEvent
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onFinish: () -> Void

        init(onFinish: @escaping () -> Void) {
            self.onFinish = onFinish
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onFinish()
        }
    }
}
