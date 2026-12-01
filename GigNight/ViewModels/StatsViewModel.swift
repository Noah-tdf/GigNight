import Foundation

/// Turns the event list into the numbers and chart series shown on the Stats screen.
struct StatsViewModel {
    struct YearStatus: Identifiable {
        let year: Int
        let status: EventStatus
        let count: Int
        var id: String { "\(year)-\(status.rawValue)" }
    }

    struct ArtistCount: Identifiable {
        let id: UUID
        let name: String
        let colorHex: String
        let count: Int
    }

    struct YearSpend: Identifiable {
        let year: Int
        let amount: Double
        var id: Int { year }
    }

    let events: [Event]

    var isEmpty: Bool { events.isEmpty }
    var attended: [Event] { events.filter { $0.status == .attended } }
    private var paid: [Event] { events.filter { $0.status != .interested } }

    var totalSpent: Double { paid.reduce(0) { $0 + $1.ticketPrice } }
    var artistsSeen: Int { Set(attended.compactMap { $0.artist?.id }).count }
    var venuesVisited: Int { Set(attended.compactMap { $0.venue?.id }).count }
    var bookedCount: Int { events.filter { $0.isUpcoming && $0.status == .ticketsBought }.count }
    var wishlistCount: Int { events.filter { $0.isUpcoming && $0.status == .interested }.count }
    var firstYear: Int? { attended.map { Calendar.current.component(.year, from: $0.date) }.min() }

    var averageRatingText: String {
        let rated = attended.filter { $0.rating > 0 }
        guard !rated.isEmpty else { return "—" }
        let average = Double(rated.map(\.rating).reduce(0, +)) / Double(rated.count)
        return String(format: "%.1f ★", average)
    }

    var upcomingCommitted: Double {
        events.filter { $0.isUpcoming && $0.status == .ticketsBought }.reduce(0) { $0 + $1.ticketPrice }
    }

    var perYear: [YearStatus] {
        let cal = Calendar.current
        var counts: [Int: [EventStatus: Int]] = [:]
        for event in events {
            let year = cal.component(.year, from: event.date)
            counts[year, default: [:]][event.status, default: 0] += 1
        }
        var result: [YearStatus] = []
        for year in counts.keys.sorted() {
            for status in EventStatus.allCases {
                if let count = counts[year]?[status] {
                    result.append(YearStatus(year: year, status: status, count: count))
                }
            }
        }
        return result
    }

    var topArtists: [ArtistCount] {
        let grouped: [UUID: [Artist]] = Dictionary(grouping: attended.compactMap(\.artist), by: \.id)
        var counts: [ArtistCount] = []
        for (id, list) in grouped {
            guard let artist = list.first else { continue }
            counts.append(ArtistCount(id: id, name: artist.name, colorHex: artist.colorHex, count: list.count))
        }
        counts.sort { lhs, rhs in
            lhs.count != rhs.count ? lhs.count > rhs.count : lhs.name < rhs.name
        }
        return Array(counts.prefix(6))
    }

    var spendByYear: [YearSpend] {
        let cal = Calendar.current
        return Dictionary(grouping: paid) { cal.component(.year, from: $0.date) }
            .map { YearSpend(year: $0.key, amount: $0.value.reduce(0) { $0 + $1.ticketPrice }) }
            .sorted { $0.year < $1.year }
    }

    var spendCaption: String {
        upcomingCommitted > 0
            ? "\(Money.compact(upcomingCommitted)) already committed to upcoming shows"
            : "Tickets bought and shows attended"
    }
}
