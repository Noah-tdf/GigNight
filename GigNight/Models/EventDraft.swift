import Foundation

/// An unsaved show coming from Gemini or Ticketmaster.
/// The editor turns it into a real `Event` (plus `Artist`/`Venue`) only when the user taps Save.
struct EventDraft: Identifiable, Hashable {
    let id = UUID()
    var artistName = ""
    var genre = ""
    var title = ""
    var venueName = ""
    var city = ""
    var address = ""
    var latitude: Double?
    var longitude: Double?
    var date: Date?
    var price: Double?
    var section = ""
    var row = ""
    var seat = ""
    var companions: [String] = []
    var status: EventStatus = .interested
    var notes = ""
    var externalURL: String?
    var ticketmasterID: String?
    /// Used as artist artwork if iTunes has no match.
    var imageURL: URL?
    /// The scanned photo, kept as the event's ticket image.
    var ticketImage: Data?
}
