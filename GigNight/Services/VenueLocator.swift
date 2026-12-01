import Foundation
import MapKit

/// Finds coordinates for a venue with Apple Maps search so it can be pinned.
@MainActor
enum VenueLocator {
    struct Place {
        let coordinate: CLLocationCoordinate2D
        let city: String?
        let street: String?
    }

    static func find(_ query: String) async -> Place? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else { return nil }
        let placemark = item.placemark
        let street = [placemark.subThoroughfare, placemark.thoroughfare].compactMap { $0 }.joined(separator: " ")
        return Place(coordinate: placemark.coordinate, city: placemark.locality, street: street.isEmpty ? nil : street)
    }

    /// Pins a venue that was created without coordinates (e.g. from an AI scan).
    static func locate(_ venue: Venue) async {
        guard venue.coordinate == nil else { return }
        let query = [venue.name, venue.address, venue.city].filter { !$0.isEmpty }.joined(separator: ", ")
        guard let place = await find(query) else { return }
        venue.latitude = place.coordinate.latitude
        venue.longitude = place.coordinate.longitude
        if venue.city.isEmpty { venue.city = place.city ?? "" }
        if venue.address.isEmpty { venue.address = place.street ?? "" }
    }
}
