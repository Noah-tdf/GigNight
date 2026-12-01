import Foundation

/// What Gemini returns for a ticket photo, poster or typed description.
private struct GeminiExtraction: Decodable {
    let artist: String?
    let eventTitle: String?
    let venue: String?
    let city: String?
    let address: String?
    let date: String?
    let genre: String?
    let price: Double?
    let section: String?
    let row: String?
    let seat: String?
    let isTicket: Bool?
    let companions: [String]?
    let notes: String?
}

private struct GeminiResponse: Decodable {
    struct Candidate: Decodable { let content: Content? }
    struct Content: Decodable { let parts: [Part]? }
    struct Part: Decodable { let text: String? }
    let candidates: [Candidate]?

    var text: String? {
        candidates?.first?.content?.parts?.compactMap(\.text).joined()
    }
}

/// Google Gemini (free tier) with structured JSON output.
/// Photo → AI extracts show details → the app saves a structured `Event`.
struct GeminiService {
    let apiKey: String
    let model: String

    private var endpoint: URL {
        URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
    }

    func extractEvent(image: Data?, text: String?) async throws -> EventDraft {
        var parts: [[String: Any]] = [["text": prompt(hasImage: image != nil, userText: text)]]
        if let image, let jpeg = ImageTools.compressedJPEG(from: image, maxDimension: 1600) {
            parts.append(["inlineData": ["mimeType": "image/jpeg", "data": jpeg.base64EncodedString()]])
        }

        let body: [String: Any] = [
            "contents": [["role": "user", "parts": parts]],
            "generationConfig": [
                "temperature": 0.1,
                "responseMimeType": "application/json",
                "responseSchema": Self.schema,
            ],
        ]

        let response: GeminiResponse = try await HTTPClient.shared.postJSON(endpoint, body: body, headers: ["x-goog-api-key": apiKey])
        guard let json = response.text?.data(using: .utf8),
              let result = try? JSONDecoder().decode(GeminiExtraction.self, from: json)
        else { throw APIError.decoding }

        let draft = makeDraft(from: result)
        guard !draft.artistName.isEmpty || !draft.title.isEmpty || !draft.venueName.isEmpty else {
            throw APIError.emptyResult
        }
        return draft
    }

    /// Cheap request used by Settings → Test.
    func ping() async throws {
        let body: [String: Any] = ["contents": [["role": "user", "parts": [["text": "Reply with the word OK."]]]]]
        let _: GeminiResponse = try await HTTPClient.shared.postJSON(endpoint, body: body, headers: ["x-goog-api-key": apiKey])
    }

    // MARK: Prompt

    private func prompt(hasImage: Bool, userText: String?) -> String {
        let today = Date.now.formatted(.dateTime.weekday(.wide).year().month(.wide).day())
        var lines = [
            "You extract live-music event details for a concert organizer app.",
            "Today is \(today).",
            hasImage
                ? "Read the attached image. It may be a concert ticket, an e-ticket screenshot, a confirmation email or a gig poster."
                : "Read the user's description of a show.",
            "Rules:",
            "- date: local start time as YYYY-MM-DDTHH:MM. If no time is given use 20:00. If no year is given choose the next occurrence after today. Resolve relative dates like 'next Friday' from today.",
            "- artist: the headliner only. eventTitle: tour or festival name if one is shown, otherwise null.",
            "- price: amount paid per ticket as a plain number, no currency symbol. null if unknown.",
            "- isTicket: true only for proof of purchase (seat, barcode, order number, 'admit one'). Posters and plans are false.",
            "- companions: first names of friends who are going (descriptions only).",
            "- Use null for anything you cannot find. Never invent seats or prices.",
        ]
        if let userText, !userText.trimmed.isEmpty {
            lines.append("User text: \"\(userText.trimmed)\"")
        }
        return lines.joined(separator: "\n")
    }

    private static let schema: [String: Any] = {
        func text() -> [String: Any] { ["type": "STRING", "nullable": true] }
        return [
            "type": "OBJECT",
            "properties": [
                "artist": text(),
                "eventTitle": text(),
                "venue": text(),
                "city": text(),
                "address": text(),
                "date": text(),
                "genre": text(),
                "price": ["type": "NUMBER", "nullable": true],
                "section": text(),
                "row": text(),
                "seat": text(),
                "isTicket": ["type": "BOOLEAN"],
                "companions": ["type": "ARRAY", "items": ["type": "STRING"]],
                "notes": text(),
            ],
            "required": ["isTicket"],
        ]
    }()

    // MARK: Mapping

    private func makeDraft(from result: GeminiExtraction) -> EventDraft {
        var draft = EventDraft()
        draft.artistName = result.artist?.trimmed ?? ""
        draft.title = result.eventTitle?.trimmed ?? ""
        draft.venueName = result.venue?.trimmed ?? ""
        draft.city = result.city?.trimmed ?? ""
        draft.address = result.address?.trimmed ?? ""
        draft.genre = result.genre?.trimmed ?? ""
        draft.date = result.date.flatMap(Self.parseDate)
        draft.price = result.price
        draft.section = result.section?.trimmed ?? ""
        draft.row = result.row?.trimmed ?? ""
        draft.seat = result.seat?.trimmed ?? ""
        draft.companions = result.companions?.map(\.trimmed).filter { !$0.isEmpty } ?? []
        draft.notes = result.notes?.trimmed ?? ""
        draft.status = result.isTicket == true ? .ticketsBought : .interested
        return draft
    }

    private static func parseDate(_ text: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        for format in ["yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) {
                return format == "yyyy-MM-dd"
                    ? Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: date)
                    : date
            }
        }
        return nil
    }
}
