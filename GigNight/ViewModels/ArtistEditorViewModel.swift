import Foundation
import SwiftData
import Observation

/// Form state for creating or editing an artist.
@Observable
final class ArtistEditorViewModel {
    let artist: Artist?
    var name: String
    var genre: String
    var colorHex: String
    var notes: String
    let previewSeed = UUID().stableSeed

    var canSave: Bool { !name.trimmed.isEmpty }

    init(artist: Artist?) {
        self.artist = artist
        name = artist?.name ?? ""
        genre = artist?.genre ?? ""
        colorHex = artist?.colorHex ?? ArtistPalette.random
        notes = artist?.notes ?? ""
    }

    @MainActor
    func save(in context: ModelContext) -> Artist {
        let target: Artist
        if let artist {
            target = artist
            // A new name means the old artwork is wrong.
            if LibraryRepository.normalized(artist.name) != LibraryRepository.normalized(name) {
                target.artworkData = nil
                target.artworkLookupDone = false
            }
        } else {
            target = Artist(name: name.trimmed)
            context.insert(target)
        }
        target.name = name.trimmed
        target.genre = genre.trimmed
        target.colorHex = colorHex
        target.notes = notes.trimmed
        try? context.save()
        Task { await ArtworkService.shared.ensureArtwork(for: target) }
        return target
    }
}
