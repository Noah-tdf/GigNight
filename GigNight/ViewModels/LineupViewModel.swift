import Foundation
import SwiftData
import Observation

struct MonthGroup: Identifiable {
    let month: Date
    var events: [Event]
    var id: Date { month }
}

/// Filtering, grouping and actions for the Lineup screen. The view supplies events from `@Query`.
@Observable
final class LineupViewModel {
    enum Scope: String, CaseIterable {
        case upcoming = "Upcoming"
        case past = "Past"
        case all = "All"
    }

    enum Sheet: Identifiable {
        case newEvent
        case smartAdd(SmartAddViewModel.Mode)
        case settings
        case edit(Event)

        var id: String {
            switch self {
            case .newEvent: "new"
            case .smartAdd(let mode): "smart-\(mode.rawValue)"
            case .settings: "settings"
            case .edit(let event): "edit-\(event.id)"
            }
        }
    }

    var scope: Scope = .upcoming
    var statusFilter: EventStatus?
    var sheet: Sheet?

    func nextEvent(in events: [Event]) -> Event? {
        events.first { $0.isUpcoming && $0.status != .attended }
    }

    func showsHero(in events: [Event]) -> Bool {
        scope == .upcoming && statusFilter == nil && nextEvent(in: events) != nil
    }

    func filtered(_ events: [Event]) -> [Event] {
        var list: [Event]
        switch scope {
        case .upcoming: list = events.filter(\.isUpcoming)
        case .past: list = Array(events.filter { !$0.isUpcoming }.reversed())
        case .all: list = events
        }
        if let statusFilter {
            list = list.filter { $0.status == statusFilter }
        }
        return list
    }

    func grouped(_ events: [Event]) -> [MonthGroup] {
        let cal = Calendar.current
        var groups: [MonthGroup] = []
        for event in filtered(events) {
            let month = cal.date(from: cal.dateComponents([.year, .month], from: event.date)) ?? event.date
            if let last = groups.last, last.month == month {
                groups[groups.count - 1].events.append(event)
            } else {
                groups.append(MonthGroup(month: month, events: [event]))
            }
        }
        return groups
    }

    @MainActor
    func setStatus(_ status: EventStatus, for event: Event) {
        event.status = status
        Task { await ReminderService.sync(event) }
    }

    @MainActor
    func delete(_ event: Event, in context: ModelContext) {
        EventActions.delete(event, in: context)
    }
}
