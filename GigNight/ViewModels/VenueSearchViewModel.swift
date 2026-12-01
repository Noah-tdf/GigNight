import Foundation
import SwiftData
import MapKit
import Observation

/// Live Apple Maps search that turns a result into a venue.
@Observable
final class VenueSearchViewModel {
    var query = ""
    private(set) var results: [MKMapItem] = []
    private(set) var isSearching = false

    var showsHint: Bool { query.trimmed.count < 2 }
    var showsNoResults: Bool { !showsHint && results.isEmpty && !isSearching }

    @MainActor
    func search() async {
        let text = query.trimmed
        guard text.count >= 2 else {
            results = []
            return
        }
        // Debounce typing.
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }

        isSearching = true
        defer { isSearching = false }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.resultTypes = [.pointOfInterest, .address]
        let response = try? await MKLocalSearch(request: request).start()
        guard !Task.isCancelled else { return }
        results = response?.mapItems ?? []
    }

    func subtitle(for item: MKMapItem) -> String {
        let p = item.placemark
        let street = [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " ")
        return [street, p.locality, p.administrativeArea].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    @MainActor
    func venue(for item: MKMapItem, in context: ModelContext) -> Venue {
        let p = item.placemark
        let venue = LibraryRepository(context: context).venue(
            named: item.name ?? "New Venue",
            city: p.locality ?? "",
            address: [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " "),
            latitude: p.coordinate.latitude,
            longitude: p.coordinate.longitude
        )
        try? context.save()
        return venue
    }
}
