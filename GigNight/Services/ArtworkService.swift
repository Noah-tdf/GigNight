import Foundation
import SwiftData

/// Downloads album artwork for artists (iTunes first, then any fallback image) and caches it in SwiftData,
/// so posters keep working offline.
@MainActor
final class ArtworkService {
    static let shared = ArtworkService()

    private var inFlight = Set<UUID>()

    func ensureArtwork(for artist: Artist, fallbackURL: URL? = nil) async {
        guard artist.artworkData == nil, !inFlight.contains(artist.id) else { return }
        inFlight.insert(artist.id)
        defer { inFlight.remove(artist.id) }

        var imageURL: URL?
        do {
            if let song = try await ITunesService().songs(by: artist.name).first {
                imageURL = song.artworkURL(size: 1000)
                if artist.genre.isEmpty { artist.genre = song.primaryGenreName ?? "" }
            }
        } catch {
            // Network problem: leave the lookup open so we retry next launch.
            if fallbackURL == nil { return }
        }

        guard let url = imageURL ?? fallbackURL,
              let data = try? await HTTPClient.shared.data(from: url),
              let jpeg = ImageTools.compressedJPEG(from: data, maxDimension: 1000)
        else {
            artist.artworkLookupDone = true
            return
        }
        artist.artworkData = jpeg
        artist.artworkLookupDone = true
    }

    /// Fills in artwork for any artist that hasn't been looked up yet (runs at launch).
    func syncMissing(in context: ModelContext) async {
        let artists = (try? context.fetch(FetchDescriptor<Artist>())) ?? []
        for artist in artists where artist.artworkData == nil && !artist.artworkLookupDone {
            await ensureArtwork(for: artist)
        }
        try? context.save()
    }
}
