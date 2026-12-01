import Foundation
import SwiftData
import Observation

/// Search and deletion for the Library (artists & venues) screen.
@Observable
final class LibraryViewModel {
    enum Segment: String, CaseIterable, Identifiable {
        case artists = "Artists"
        case venues = "Venues"
        var id: Self { self }
    }

    var segment: Segment = .artists
    var search = ""
    var showingNewArtist = false
    var showingVenueSearch = false

    var searchPrompt: String {
        segment == .artists ? "Search artists or genres" : "Search venues or cities"
    }

    func filteredArtists(_ artists: [Artist]) -> [Artist] {
        let query = search.trimmed
        guard !query.isEmpty else { return artists }
        return artists.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.genre.localizedCaseInsensitiveContains(query) }
    }

    func filteredVenues(_ venues: [Venue]) -> [Venue] {
        let query = search.trimmed
        guard !query.isEmpty else { return venues }
        return venues.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.city.localizedCaseInsensitiveContains(query) }
    }

    @MainActor
    func delete<Model: PersistentModel>(_ models: [Model], in context: ModelContext) {
        models.forEach(context.delete)
        try? context.save()
    }
}
