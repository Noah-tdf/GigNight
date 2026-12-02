import Foundation

/// Built-in Montréal shows Discover shows until a Ticketmaster key is added.
/// Dates are relative to today so the list always looks upcoming.
enum FeaturedShows {
    private struct Spot {
        let name: String
        let address: String
        let latitude: Double
        let longitude: Double
    }

    private static let bellCentre = Spot(name: "Bell Centre", address: "1909 Av. des Canadiens-de-Montréal", latitude: 45.4961, longitude: -73.5693)
    private static let mtelus = Spot(name: "MTELUS", address: "59 Rue Sainte-Catherine E", latitude: 45.5101, longitude: -73.5631)
    private static let olympia = Spot(name: "L'Olympia", address: "1004 Rue Sainte-Catherine E", latitude: 45.5163, longitude: -73.5576)
    private static let placeBell = Spot(name: "Place Bell", address: "1950 Rue Claude-Gagné, Laval", latitude: 45.5566, longitude: -73.7215)
    private static let corona = Spot(name: "Théâtre Beanfield", address: "2490 Rue Notre-Dame O", latitude: 45.4836, longitude: -73.5786)
    private static let clubSoda = Spot(name: "Club Soda", address: "1225 Boul. Saint-Laurent", latitude: 45.5100, longitude: -73.5626)
    private static let wilfrid = Spot(name: "Salle Wilfrid-Pelletier", address: "175 Rue Sainte-Catherine O", latitude: 45.5081, longitude: -73.5667)
    private static let studioTD = Spot(name: "Studio TD", address: "305 Rue Sainte-Catherine O", latitude: 45.5085, longitude: -73.5665)
    private static let jeanDrapeau = Spot(name: "Parc Jean-Drapeau", address: "1 Circuit Gilles-Villeneuve", latitude: 45.5088, longitude: -73.5332)

    // (artist, tour, genre, venue, days from today, hour, min price, max price)
    private static let lineup: [(String, String, String, Spot, Int, Int, Double, Double)] = [
        ("Charlotte Cardin", "Charlotte Cardin — Live", "Pop", bellCentre, 6, 20, 59, 139),
        ("Hozier", "Unreal Unearth Tour", "Rock", placeBell, 11, 19, 75, 189),
        ("Fred again..", "Fred again.. — Live", "Electronic", jeanDrapeau, 17, 21, 89, 210),
        ("Arcade Fire", "Arcade Fire", "Alternative", mtelus, 23, 20, 65, 120),
        ("Tyler, The Creator", "Tyler, The Creator", "Hip-Hop/Rap", bellCentre, 29, 20, 95, 260),
        ("Laufey", "Laufey — A Night at the Symphony", "Jazz", wilfrid, 36, 19, 69, 165),
        ("Men I Trust", "Men I Trust", "Indie", olympia, 44, 20, 39, 59),
        ("Kaytranada", "Kaytranada", "Dance", corona, 51, 22, 49, 85),
        ("Clairo", "Clairo", "Indie", studioTD, 58, 20, 45, 79),
        ("The Beaches", "The Beaches", "Rock", clubSoda, 66, 20, 35, 55),
    ]

    static func events(city: String) -> [DiscoveredEvent] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return lineup.enumerated().map { index, show in
            let (artist, tour, genre, spot, days, hour, low, high) = show
            let day = calendar.date(byAdding: .day, value: days, to: today) ?? today
            let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
            return DiscoveredEvent(
                id: "gignight-featured-\(index + 1)",
                name: tour,
                artistName: artist,
                genre: genre,
                date: date,
                hasTime: true,
                venueName: spot.name,
                city: spot.address.hasSuffix("Laval") ? "Laval" : "Montréal",
                address: spot.address,
                latitude: spot.latitude,
                longitude: spot.longitude,
                imageURL: nil,
                priceMin: low,
                priceMax: high,
                currency: "CAD",
                url: nil
            )
        }
    }
}
