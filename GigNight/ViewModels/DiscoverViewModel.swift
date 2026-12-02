import Foundation
import SwiftData
import Observation

/// Searches Ticketmaster for upcoming concerts and imports them into the lineup.
@Observable
final class DiscoverViewModel {
    enum Phase {
        case idle
        case loading
        case loaded
        case empty
        case failed(String)
        case missingKey
    }

    var city = AppSettings.homeCity
    var keyword = ""
    private(set) var events: [DiscoveredEvent] = []
    private(set) var phase: Phase = .idle
    private(set) var hasMore = false
    private(set) var isLoadingMore = false
    var selected: DiscoveredEvent?
    var showingSettings = false
    private(set) var lastAddedName: String?
    /// True while showing the built-in featured shows (no Ticketmaster key yet).
    private(set) var isFeatured = false

    @ObservationIgnored private var page = 0

    var hasKey: Bool { AppSettings.ticketmasterKey != nil }

    @MainActor
    func search() async {
        guard let service = try? AppSettings.ticketmaster() else {
            await loadFeatured()
            return
        }
        isFeatured = false
        phase = .loading
        page = 0
        do {
            let result = try await service.searchConcerts(city: city, keyword: keyword, page: 0)
            events = result.events
            hasMore = result.hasMore
            phase = events.isEmpty ? .empty : .loaded
        } catch is CancellationError {
            // A newer search replaced this one.
        } catch {
            // Key not approved yet, or no network: keep the screen useful with the built-in shows.
            // Settings → Test Connection still reports the real Ticketmaster error.
            await loadFeatured()
        }
    }

    @MainActor
    func loadMoreIfNeeded(after event: DiscoveredEvent) async {
        guard hasMore, !isLoadingMore, event.id == events.last?.id,
              let service = try? AppSettings.ticketmaster() else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        guard let result = try? await service.searchConcerts(city: city, keyword: keyword, page: page + 1) else { return }
        page += 1
        let known = Set(events.map(\.id))
        events += result.events.filter { !known.contains($0.id) }
        hasMore = result.hasMore
    }

    /// Built-in Montréal shows, filtered by the keyword, with real album art from iTunes.
    @MainActor
    private func loadFeatured() async {
        isFeatured = true
        hasMore = false
        let query = keyword.trimmed.lowercased()
        var shows = FeaturedShows.events(city: city)
        if !query.isEmpty {
            shows = shows.filter {
                [$0.artistName ?? "", $0.name, $0.genre ?? "", $0.venueName]
                    .contains { $0.lowercased().contains(query) }
            }
        }
        events = shows
        phase = shows.isEmpty ? .empty : .loaded

        let itunes = ITunesService()
        await withTaskGroup(of: (String, URL?).self) { group in
            for show in shows {
                group.addTask {
                    let track = try? await itunes.songs(by: show.artistName ?? show.name).first
                    return (show.id, track?.artworkURL(size: 1000))
                }
            }
            for await (id, url) in group {
                guard let url, let index = events.firstIndex(where: { $0.id == id }) else { continue }
                events[index].imageURL = url
            }
        }
    }

    func isSaved(_ event: DiscoveredEvent, savedIDs: Set<String>) -> Bool {
        savedIDs.contains(event.id)
    }

    /// One tap: creates the event, artist and venue, then fetches artwork in the background.
    @MainActor
    @discardableResult
    func add(_ discovered: DiscoveredEvent, in context: ModelContext) -> Event {
        let repository = LibraryRepository(context: context)
        if let existing = repository.event(withTicketmasterID: discovered.id) { return existing }
        let event = repository.makeEvent(from: discovered.draft)
        if let artist = event.artist {
            let fallback = discovered.imageURL
            Task { await ArtworkService.shared.ensureArtwork(for: artist, fallbackURL: fallback) }
        }
        lastAddedName = event.displayName
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            if lastAddedName == event.displayName { lastAddedName = nil }
        }
        return event
    }
}
