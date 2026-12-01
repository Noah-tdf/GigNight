import Foundation
import SwiftData
import Observation

/// Form state and save logic for creating or editing a show.
/// Also accepts an `EventDraft` from Gemini or Ticketmaster and resolves it to existing artists/venues.
@Observable
final class EventEditorViewModel {
    let event: Event?

    var artist: Artist?
    var newArtistName = ""
    var venue: Venue?
    var newVenueName = ""
    var newVenueCity = ""
    var title = ""
    var date: Date
    var status: EventStatus = .interested
    var priceText = ""
    var section = ""
    var row = ""
    var seat = ""
    var companions: [String] = []
    var companionDraft = ""
    var reminder: ReminderOption = .day
    var notes = ""
    var ticketImage: Data?

    /// Extra context carried from a draft.
    private var genre = ""
    private var venueAddress = ""
    private var venueLatitude: Double?
    private var venueLongitude: Double?
    private var externalURL: String?
    private var ticketmasterID: String?
    private var artworkFallbackURL: URL?
    private var needsDraftResolution = false

    var isNew: Bool { event == nil }

    var canSave: Bool {
        artist != nil || !newArtistName.trimmed.isEmpty || !title.trimmed.isEmpty
    }

    init(event: Event? = nil, artist presetArtist: Artist? = nil, venue presetVenue: Venue? = nil, draft: EventDraft? = nil) {
        self.event = event
        date = event?.date ?? Self.defaultDate

        if let event {
            artist = event.artist
            venue = event.venue
            title = event.title
            status = event.status
            priceText = Self.priceString(event.ticketPrice)
            section = event.section
            row = event.row
            seat = event.seat
            companions = event.companions
            reminder = ReminderOption(rawValue: event.reminderMinutes) ?? .none
            notes = event.notes
            ticketImage = event.ticketImage
        } else {
            artist = presetArtist
            venue = presetVenue
        }

        if let draft { apply(draft) }
    }

    private func apply(_ draft: EventDraft) {
        newArtistName = draft.artistName
        newVenueName = draft.venueName
        newVenueCity = draft.city
        venueAddress = draft.address
        venueLatitude = draft.latitude
        venueLongitude = draft.longitude
        genre = draft.genre
        title = draft.title
        if let draftDate = draft.date { date = draftDate }
        status = draft.status
        priceText = Self.priceString(draft.price ?? 0)
        section = draft.section
        row = draft.row
        seat = draft.seat
        companions = draft.companions
        notes = draft.notes
        externalURL = draft.externalURL
        ticketmasterID = draft.ticketmasterID
        artworkFallbackURL = draft.imageURL
        if draft.status == .ticketsBought { ticketImage = draft.ticketImage }
        needsDraftResolution = true
    }

    /// Picks existing library entries that match the draft's names so we don't create duplicates.
    func resolveDraft(artists: [Artist], venues: [Venue]) {
        guard needsDraftResolution else { return }
        needsDraftResolution = false
        let artistKey = LibraryRepository.normalized(newArtistName)
        if let match = artists.first(where: { LibraryRepository.normalized($0.name) == artistKey }), !artistKey.isEmpty {
            artist = match
            newArtistName = ""
        }
        let venueKey = LibraryRepository.normalized(newVenueName)
        if let match = venues.first(where: { LibraryRepository.normalized($0.name) == venueKey }), !venueKey.isEmpty {
            venue = match
            newVenueName = ""
        }
    }

    func addCompanion() {
        let name = companionDraft.trimmed
        guard !name.isEmpty else { return }
        if !companions.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
            companions.append(name)
        }
        companionDraft = ""
    }

    func removeCompanions(at offsets: IndexSet) {
        companions.remove(atOffsets: offsets)
    }

    @MainActor
    @discardableResult
    func save(in context: ModelContext) -> Event {
        addCompanion()
        let repository = LibraryRepository(context: context)

        let target: Event
        if let event {
            target = event
        } else {
            target = Event()
            context.insert(target)
        }

        let resolvedArtist = artist
            ?? (newArtistName.trimmed.isEmpty ? nil : repository.artist(named: newArtistName, genre: genre))
        let resolvedVenue = venue
            ?? (newVenueName.trimmed.isEmpty ? nil : repository.venue(
                named: newVenueName, city: newVenueCity, address: venueAddress,
                latitude: venueLatitude, longitude: venueLongitude))

        target.artist = resolvedArtist
        target.venue = resolvedVenue
        target.title = title.trimmed
        target.date = date
        target.status = status
        target.ticketPrice = Self.parsePrice(priceText)
        target.section = section.trimmed
        target.row = row.trimmed
        target.seat = seat.trimmed
        target.companions = companions
        target.reminderMinutes = reminder.rawValue
        target.notes = notes.trimmed
        if target.ticketImage == nil { target.ticketImage = ticketImage }
        if let ticketmasterID { target.ticketmasterID = ticketmasterID }
        if let externalURL { target.externalURL = externalURL }
        try? context.save()

        // Follow-up work that needs the network runs in the background.
        Task { await ReminderService.sync(target) }
        if let resolvedArtist {
            let fallback = artworkFallbackURL
            Task { await ArtworkService.shared.ensureArtwork(for: resolvedArtist, fallbackURL: fallback) }
        }
        if let resolvedVenue, resolvedVenue.coordinate == nil {
            Task { await VenueLocator.locate(resolvedVenue) }
        }
        return target
    }

    // MARK: Helpers

    private static var defaultDate: Date {
        let cal = Calendar.current
        let day = cal.date(byAdding: .day, value: 14, to: .now) ?? .now
        return cal.date(bySettingHour: 20, minute: 0, second: 0, of: day) ?? day
    }

    private static func priceString(_ value: Double) -> String {
        value > 0 ? value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) : ""
    }

    static func parsePrice(_ text: String) -> Double {
        let cleaned = text.replacingOccurrences(of: ",", with: ".").filter { "0123456789.".contains($0) }
        return Double(cleaned) ?? 0
    }
}
