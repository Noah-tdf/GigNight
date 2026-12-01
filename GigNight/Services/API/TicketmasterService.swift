import Foundation

/// A concert found through Ticketmaster Discover, flattened for the UI.
struct DiscoveredEvent: Identifiable, Hashable {
    let id: String
    let name: String
    let artistName: String?
    let genre: String?
    let date: Date
    let hasTime: Bool
    let venueName: String
    let city: String
    let address: String
    let latitude: Double?
    let longitude: Double?
    let imageURL: URL?
    let priceMin: Double?
    let priceMax: Double?
    let currency: String?
    let url: URL?

    var priceLabel: String? {
        guard let priceMin else { return nil }
        let code = currency ?? Money.code
        let low = priceMin.formatted(.currency(code: code).precision(.fractionLength(0)))
        guard let priceMax, priceMax > priceMin else { return "From \(low)" }
        return "\(low)–\(priceMax.formatted(.currency(code: code).precision(.fractionLength(0))))"
    }

    var draft: EventDraft {
        var draft = EventDraft()
        draft.artistName = artistName ?? ""
        draft.genre = genre ?? ""
        // Keep the tour name only when it says more than the artist name.
        if let artistName, name.caseInsensitiveCompare(artistName) != .orderedSame { draft.title = name }
        if artistName == nil { draft.title = name }
        draft.venueName = venueName
        draft.city = city
        draft.address = address
        draft.latitude = latitude
        draft.longitude = longitude
        draft.date = date
        draft.price = priceMin
        draft.status = .interested
        draft.externalURL = url?.absoluteString
        draft.ticketmasterID = id
        draft.imageURL = imageURL
        return draft
    }
}

// MARK: - Ticketmaster JSON

private struct TMResponse: Decodable {
    struct Embedded: Decodable { let events: [Lossy<TMEvent>] }
    struct Page: Decodable { let number: Int; let totalPages: Int }
    let embedded: Embedded?
    let page: Page?
    enum CodingKeys: String, CodingKey { case embedded = "_embedded", page }
}

private struct TMEvent: Decodable {
    struct Image: Decodable { let url: String?; let width: Int?; let ratio: String? }
    struct Start: Decodable { let localDate: String?; let localTime: String?; let dateTime: String? }
    struct Dates: Decodable { let start: Start? }
    struct Price: Decodable { let min: Double?; let max: Double?; let currency: String? }
    struct Named: Decodable { let name: String? }
    struct Classification: Decodable { let genre: Named? }
    struct Location: Decodable { let latitude: String?; let longitude: String? }
    struct Address: Decodable { let line1: String? }
    struct Venue: Decodable {
        let name: String?
        let city: Named?
        let address: Address?
        let location: Location?
        let timezone: String?
    }
    struct Embedded: Decodable { let venues: [Venue]?; let attractions: [Named]? }

    let id: String
    let name: String
    let url: String?
    let images: [Image]?
    let dates: Dates?
    let priceRanges: [Price]?
    let classifications: [Classification]?
    let embedded: Embedded?

    enum CodingKeys: String, CodingKey {
        case id, name, url, images, dates, priceRanges, classifications
        case embedded = "_embedded"
    }
}

/// Ticketmaster Discovery API v2 — needs a free consumer key (Settings).
struct TicketmasterService {
    let apiKey: String

    func searchConcerts(city: String, keyword: String, page: Int) async throws -> (events: [DiscoveredEvent], hasMore: Bool) {
        var components = URLComponents(string: "https://app.ticketmaster.com/discovery/v2/events.json")!
        var items = [
            URLQueryItem(name: "apikey", value: apiKey),
            URLQueryItem(name: "classificationName", value: "music"),
            URLQueryItem(name: "sort", value: "date,asc"),
            URLQueryItem(name: "size", value: "30"),
            URLQueryItem(name: "page", value: String(page)),
        ]
        // Ticketmaster stores city names without accents ("Montreal").
        let plainCity = city.folding(options: .diacriticInsensitive, locale: .current).trimmed
        if !plainCity.isEmpty { items.append(URLQueryItem(name: "city", value: plainCity)) }
        if !keyword.trimmed.isEmpty { items.append(URLQueryItem(name: "keyword", value: keyword.trimmed)) }
        components.queryItems = items
        guard let url = components.url else { throw APIError.emptyResult }

        let response: TMResponse = try await HTTPClient.shared.get(url)
        let events = (response.embedded?.events ?? []).compactMap(\.value).compactMap(Self.flatten)
        let hasMore = response.page.map { $0.number + 1 < $0.totalPages } ?? false
        return (events, hasMore)
    }

    private static func flatten(_ event: TMEvent) -> DiscoveredEvent? {
        let venue = event.embedded?.venues?.first
        guard let date = parseDate(event.dates?.start, timeZone: venue?.timezone) else { return nil }

        let image = (event.images ?? [])
            .filter { $0.ratio == "16_9" }
            .max { ($0.width ?? 0) < ($1.width ?? 0) } ?? event.images?.first
        let genre = event.classifications?.first?.genre?.name

        return DiscoveredEvent(
            id: event.id,
            name: event.name,
            artistName: event.embedded?.attractions?.first?.name,
            genre: genre == "Undefined" ? nil : genre,
            date: date,
            hasTime: event.dates?.start?.localTime != nil || event.dates?.start?.dateTime != nil,
            venueName: venue?.name ?? "Venue TBA",
            city: venue?.city?.name ?? "",
            address: venue?.address?.line1 ?? "",
            latitude: venue?.location?.latitude.flatMap(Double.init),
            longitude: venue?.location?.longitude.flatMap(Double.init),
            imageURL: image?.url.flatMap(URL.init(string:)),
            priceMin: event.priceRanges?.first?.min,
            priceMax: event.priceRanges?.first?.max,
            currency: event.priceRanges?.first?.currency,
            url: event.url.flatMap(URL.init(string:))
        )
    }

    private static func parseDate(_ start: TMEvent.Start?, timeZone: String?) -> Date? {
        guard let start else { return nil }
        if let dateTime = start.dateTime, let date = try? Date(dateTime, strategy: .iso8601) {
            return date
        }
        guard let localDate = start.localDate else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone.flatMap(TimeZone.init(identifier:)) ?? .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: "\(localDate) \(start.localTime ?? "20:00:00")")
    }
}
