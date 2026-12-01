import SwiftUI

enum EventStatus: String, CaseIterable, Identifiable, Codable {
    case interested
    case ticketsBought
    case attended

    var id: String { rawValue }

    var title: String {
        switch self {
        case .interested: "Interested"
        case .ticketsBought: "Tickets Bought"
        case .attended: "Attended"
        }
    }

    var short: String {
        switch self {
        case .interested: "Interested"
        case .ticketsBought: "Got Tickets"
        case .attended: "Went"
        }
    }

    var symbol: String {
        switch self {
        case .interested: "sparkles"
        case .ticketsBought: "ticket.fill"
        case .attended: "checkmark"
        }
    }

    var color: Color {
        switch self {
        case .interested: Theme.amber
        case .ticketsBought: Theme.stage
        case .attended: Theme.sage
        }
    }

    var order: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}
