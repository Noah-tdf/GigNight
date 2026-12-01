import Foundation
import Observation

/// Loads an artist's popular songs (with preview clips) from iTunes for the "Pre-show playlist".
@Observable
final class ArtistMediaViewModel {
    enum State {
        case idle
        case loading
        case loaded([ITunesTrack])
        case empty
        case failed(String)
    }

    private(set) var state: State = .idle
    @ObservationIgnored private var loadedName: String?

    @MainActor
    func load(artistName: String) async {
        guard loadedName != artistName else { return }
        state = .loading
        do {
            let tracks = try await ITunesService().topTracks(for: artistName, limit: 6)
            state = tracks.isEmpty ? .empty : .loaded(tracks)
            loadedName = artistName
        } catch is CancellationError {
            state = .idle
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
