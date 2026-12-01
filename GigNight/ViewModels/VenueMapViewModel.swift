import SwiftUI
import MapKit
import Observation

/// Camera and selection state for the venue map.
@Observable
final class VenueMapViewModel {
    var position: MapCameraPosition = .automatic
    var selectedID: UUID?

    func mapped(_ venues: [Venue]) -> [Venue] {
        venues.filter { $0.coordinate != nil }
    }

    func selected(in venues: [Venue]) -> Venue? {
        venues.first { $0.id == selectedID }
    }

    func totalShows(_ venues: [Venue]) -> Int {
        mapped(venues).reduce(0) { $0 + $1.events.count }
    }

    func focusSelection(in venues: [Venue]) {
        guard let coordinate = selected(in: venues)?.coordinate else { return }
        position = .camera(MapCamera(centerCoordinate: coordinate, distance: 3500, pitch: 45))
    }

    func reset() {
        selectedID = nil
        position = .automatic
    }
}
