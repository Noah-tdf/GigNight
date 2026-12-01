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

    @ObservationIgnored private var page = 0

    var hasKey: Bool { AppSettings.ticketmasterKey != nil }

    @MainActor
    func search() async {
        guard let service = try? AppSettings.ticketmaster() else {
            phase = .missingKey
            return
        }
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
            phase = .failed(error.localizedDescription)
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
