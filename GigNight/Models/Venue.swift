import Foundation
import CoreLocation
import SwiftData

@Model
final class Venue {
    var id: UUID = UUID()
    var name: String = ""
    var city: String = ""
    var address: String = ""
    var latitude: Double?
    var longitude: Double?
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .nullify, inverse: \Event.venue) var events: [Event] = []

    init(name: String, city: String = "", address: String = "", latitude: Double? = nil, longitude: Double? = nil) {
        self.name = name
        self.city = city
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var upcomingEvents: [Event] {
        events.filter(\.isUpcoming).sorted { $0.date < $1.date }
    }

    var pastEvents: [Event] {
        events.filter { !$0.isUpcoming }.sorted { $0.date > $1.date }
    }

    var fullAddress: String {
        [address, city].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var mapsURL: URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        var items = [URLQueryItem(name: "q", value: name)]
        if let latitude, let longitude {
            items.append(URLQueryItem(name: "ll", value: "\(latitude),\(longitude)"))
        } else if !fullAddress.isEmpty {
            items.append(URLQueryItem(name: "address", value: fullAddress))
        }
        components?.queryItems = items
        return components?.url
    }

    var seed: Int { id.stableSeed }
}
