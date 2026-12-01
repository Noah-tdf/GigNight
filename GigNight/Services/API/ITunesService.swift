import Foundation

/// A song from the iTunes Search API, with a 30-second preview clip.
struct ITunesTrack: Decodable, Identifiable, Hashable {
    let trackId: Int
    let trackName: String
    let artistName: String
    let collectionName: String?
    let previewUrl: URL?
    let artworkUrl100: URL?
    let primaryGenreName: String?
    let trackTimeMillis: Int?

    var id: Int { trackId }

    /// iTunes serves any square size by rewriting the URL.
    func artworkURL(size: Int) -> URL? {
        guard let artworkUrl100 else { return nil }
        return URL(string: artworkUrl100.absoluteString.replacingOccurrences(of: "100x100bb", with: "\(size)x\(size)bb"))
    }
}

private struct ITunesSearchResponse: Decodable {
    let results: [Lossy<ITunesTrack>]
}

/// iTunes Search API — free, no key required. Used for artwork, genres and preview clips.
struct ITunesService {
    func songs(by artist: String) async throws -> [ITunesTrack] {
        var components = URLComponents(string: "https://itunes.apple.com/search")!
        components.queryItems = [
            URLQueryItem(name: "term", value: artist),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "attribute", value: "artistTerm"),
            URLQueryItem(name: "limit", value: "60"),
            URLQueryItem(name: "country", value: Locale.current.region?.identifier ?? "US"),
        ]
        guard let url = components.url else { throw APIError.emptyResult }
        let response: ITunesSearchResponse = try await HTTPClient.shared.get(url)
        let all = response.results.compactMap(\.value)

        // Keep songs by this exact artist; fall back to loose matches for names like "SZA & Kendrick".
        let key = Self.key(artist)
        let exact = all.filter { Self.key($0.artistName) == key }
        return exact.isEmpty ? all.filter { Self.key($0.artistName).contains(key) } : exact
    }

    /// Popular songs with a playable preview, one per title.
    func topTracks(for artist: String, limit: Int = 8) async throws -> [ITunesTrack] {
        var seen = Set<String>()
        return try await songs(by: artist)
            .filter { $0.previewUrl != nil }
            .filter { seen.insert(Self.key($0.trackName)).inserted }
            .prefix(limit)
            .map { $0 }
    }

    private static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .replacingOccurrences(of: "the ", with: "")
            .trimmingCharacters(in: .whitespaces)
    }
}
