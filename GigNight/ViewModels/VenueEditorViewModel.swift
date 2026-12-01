import Foundation
import SwiftData
import MapKit
import Observation

/// Form state for creating or editing a venue, with Apple Maps lookup.
@Observable
final class VenueEditorViewModel {
    let venue: Venue?
    var name: String
    var city: String
    var address: String
    var latitude: Double?
    var longitude: Double?
    var isLocating = false
    var locateFailed = false

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var canSave: Bool { !name.trimmed.isEmpty }
    var canLocate: Bool { !name.trimmed.isEmpty || !address.trimmed.isEmpty }

    init(venue: Venue?) {
        self.venue = venue
        name = venue?.name ?? ""
        city = venue?.city ?? ""
        address = venue?.address ?? ""
        latitude = venue?.latitude
        longitude = venue?.longitude
    }

    @MainActor
    func locate() async {
        isLocating = true
        locateFailed = false
        defer { isLocating = false }
        let query = [name, address, city].map(\.trimmed).filter { !$0.isEmpty }.joined(separator: ", ")
        guard let place = await VenueLocator.find(query) else {
            locateFailed = true
            return
        }
        latitude = place.coordinate.latitude
        longitude = place.coordinate.longitude
        if city.trimmed.isEmpty { city = place.city ?? "" }
        if address.trimmed.isEmpty { address = place.street ?? "" }
    }

    @MainActor
    func save(in context: ModelContext) -> Venue {
        let target: Venue
        if let venue {
            target = venue
        } else {
            target = Venue(name: name.trimmed)
            context.insert(target)
        }
        target.name = name.trimmed
        target.city = city.trimmed
        target.address = address.trimmed
        target.latitude = latitude
        target.longitude = longitude
        try? context.save()
        return target
    }
}
