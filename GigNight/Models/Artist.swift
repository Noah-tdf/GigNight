import Foundation
import SwiftData

@Model
final class Artist {
    var id: UUID = UUID()
    var name: String = ""
    var genre: String = ""
    var colorHex: String = "FF4F2B"
    var notes: String = ""
    var createdAt: Date = Date.now
    /// Album artwork downloaded from the iTunes Search API.
    @Attribute(.externalStorage) var artworkData: Data?
    /// True once a lookup finished (found or not), so we don't hit the API on every launch.
    var artworkLookupDone: Bool = false

    @Relationship(deleteRule: .nullify, inverse: \Event.artist) var events: [Event] = []

    init(name: String, genre: String = "", colorHex: String = ArtistPalette.random) {
        self.name = name
        self.genre = genre
        self.colorHex = colorHex
    }

    var upcomingEvents: [Event] {
        events.filter(\.isUpcoming).sorted { $0.date < $1.date }
    }

    var pastEvents: [Event] {
        events.filter { !$0.isUpcoming }.sorted { $0.date > $1.date }
    }

    var attendedCount: Int {
        events.filter { $0.status == .attended }.count
    }

    var averageRating: Double? {
        let rated = events.filter { $0.rating > 0 }
        guard !rated.isEmpty else { return nil }
        return Double(rated.map(\.rating).reduce(0, +)) / Double(rated.count)
    }

    var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.compactMap(\.first).map(String.init).joined().uppercased()
    }

    var seed: Int { id.stableSeed }
}
