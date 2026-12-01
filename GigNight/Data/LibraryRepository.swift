import Foundation
import SwiftData

/// Data layer: find-or-create logic for artists and venues and whole-store operations,
/// so ViewModels never duplicate SwiftData fetching code.
@MainActor
struct LibraryRepository {
    let context: ModelContext

    // MARK: Artists

    func existingArtist(named name: String) -> Artist? {
        let key = Self.normalized(name)
        guard !key.isEmpty else { return nil }
        let artists = (try? context.fetch(FetchDescriptor<Artist>())) ?? []
        return artists.first { Self.normalized($0.name) == key }
    }

    func artist(named name: String, genre: String = "") -> Artist {
        if let existing = existingArtist(named: name) {
            if existing.genre.isEmpty, !genre.isEmpty { existing.genre = genre }
            return existing
        }
        let artist = Artist(name: name.trimmed, genre: genre.trimmed)
        context.insert(artist)
        return artist
    }

    // MARK: Venues

    func existingVenue(named name: String, city: String = "") -> Venue? {
        let key = Self.normalized(name)
        guard !key.isEmpty else { return nil }
        let cityKey = Self.normalized(city)
        let venues = (try? context.fetch(FetchDescriptor<Venue>())) ?? []
        return venues.first {
            Self.normalized($0.name) == key && (cityKey.isEmpty || Self.normalized($0.city) == cityKey)
        }
    }

    func venue(named name: String, city: String, address: String, latitude: Double?, longitude: Double?) -> Venue {
        if let existing = existingVenue(named: name, city: city) {
            if existing.coordinate == nil, let latitude, let longitude {
                existing.latitude = latitude
                existing.longitude = longitude
            }
            if existing.address.isEmpty { existing.address = address }
            return existing
        }
        let venue = Venue(name: name.trimmed, city: city.trimmed, address: address.trimmed,
                          latitude: latitude, longitude: longitude)
        context.insert(venue)
        return venue
    }

    // MARK: Events

    func event(withTicketmasterID id: String) -> Event? {
        let descriptor = FetchDescriptor<Event>(predicate: #Predicate { $0.ticketmasterID == id })
        return try? context.fetch(descriptor).first
    }

    /// One-tap import used by Discover.
    func makeEvent(from draft: EventDraft) -> Event {
        let event = Event(title: draft.title, date: draft.date ?? .now, status: draft.status)
        context.insert(event)
        if !draft.artistName.isEmpty {
            event.artist = artist(named: draft.artistName, genre: draft.genre)
        }
        if !draft.venueName.isEmpty {
            event.venue = venue(named: draft.venueName, city: draft.city, address: draft.address,
                                latitude: draft.latitude, longitude: draft.longitude)
        }
        event.ticketPrice = draft.price ?? 0
        event.ticketmasterID = draft.ticketmasterID
        event.externalURL = draft.externalURL
        event.notes = draft.notes
        try? context.save()
        return event
    }

    // MARK: Store

    func eraseEverything() {
        let events = (try? context.fetch(FetchDescriptor<Event>())) ?? []
        events.forEach(ReminderService.cancel)
        try? context.delete(model: EventPhoto.self)
        try? context.delete(model: Event.self)
        try? context.delete(model: Artist.self)
        try? context.delete(model: Venue.self)
        try? context.save()
    }

    func reloadSampleData() {
        eraseEverything()
        SampleData.seed(into: context)
    }

    nonisolated static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
