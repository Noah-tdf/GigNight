import Foundation
import SwiftData

@Model
final class Event {
    var id: UUID = UUID()
    /// Tour or festival name. Optional when an artist is set.
    var title: String = ""
    var date: Date = Date.now
    var statusRaw: String = EventStatus.interested.rawValue
    var ticketPrice: Double = 0
    var section: String = ""
    var row: String = ""
    var seat: String = ""
    var companions: [String] = []
    var notes: String = ""
    /// 0 means not rated yet.
    var rating: Int = 0
    /// Minutes before the show to send a reminder. 0 means none.
    var reminderMinutes: Int = 0
    @Attribute(.externalStorage) var ticketImage: Data?
    /// Set when the show was imported from Ticketmaster Discover.
    var ticketmasterID: String?
    var externalURL: String?
    var createdAt: Date = Date.now

    var artist: Artist?
    var venue: Venue?
    @Relationship(deleteRule: .cascade, inverse: \EventPhoto.event) var photos: [EventPhoto] = []

    init(title: String = "", date: Date = .now, status: EventStatus = .interested) {
        self.title = title
        self.date = date
        self.statusRaw = status.rawValue
    }

    var status: EventStatus {
        get { EventStatus(rawValue: statusRaw) ?? .interested }
        set { statusRaw = newValue.rawValue }
    }

    var isUpcoming: Bool {
        date >= Calendar.current.startOfDay(for: .now)
    }

    var displayName: String {
        if let artist { return artist.name }
        return title.isEmpty ? "Untitled Show" : title
    }

    /// The tour name, shown under the artist when both exist.
    var subtitle: String? {
        artist != nil && !title.isEmpty ? title : nil
    }

    var venueLine: String {
        guard let venue else { return "Venue TBA" }
        return venue.city.isEmpty ? venue.name : "\(venue.name) · \(venue.city)"
    }

    var ticketNumber: String {
        "GN-" + id.uuidString.prefix(8).uppercased()
    }

    var daysAway: Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: cal.startOfDay(for: date)).day ?? 0
    }

    var countdownLabel: String {
        switch daysAway {
        case ..<0: date.formatted(.relative(presentation: .named)).uppercased()
        case 0: "TONIGHT"
        case 1: "TOMORROW"
        default: "IN \(daysAway) DAYS"
        }
    }

    var sortedPhotos: [EventPhoto] {
        photos.sorted { $0.createdAt < $1.createdAt }
    }
}
