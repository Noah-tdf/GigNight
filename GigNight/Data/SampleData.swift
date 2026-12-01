import Foundation
import SwiftData

/// Demo lineup inserted on first launch so the app never opens empty.
@MainActor
enum SampleData {
    static func seed(into context: ModelContext) {
        let artists = [
            Artist(name: "Arctic Monkeys", genre: "Indie Rock", colorHex: "FF4F2B"),
            Artist(name: "Charlotte Cardin", genre: "Pop", colorHex: "E86AA6"),
            Artist(name: "Kaytranada", genre: "Electronic", colorHex: "6C8CFF"),
            Artist(name: "Fontaines D.C.", genre: "Post-Punk", colorHex: "8BC79A"),
            Artist(name: "SZA", genre: "R&B", colorHex: "F5C451"),
            Artist(name: "Bon Iver", genre: "Folk", colorHex: "5FC2C9"),
        ]
        let venues = [
            Venue(name: "Bell Centre", city: "Montréal", address: "1909 Av. des Canadiens-de-Montréal",
                  latitude: 45.4961, longitude: -73.5693),
            Venue(name: "MTELUS", city: "Montréal", address: "59 Rue Sainte-Catherine E",
                  latitude: 45.5101, longitude: -73.5631),
            Venue(name: "L'Olympia", city: "Montréal", address: "1004 Rue Sainte-Catherine E",
                  latitude: 45.5163, longitude: -73.5576),
            Venue(name: "Place Bell", city: "Laval", address: "1950 Rue Claude-Gagné",
                  latitude: 45.5566, longitude: -73.7215),
            Venue(name: "Parc Jean-Drapeau", city: "Montréal", address: "1 Circuit Gilles-Villeneuve",
                  latitude: 45.5088, longitude: -73.5332),
            Venue(name: "Scotiabank Arena", city: "Toronto", address: "40 Bay St",
                  latitude: 43.6435, longitude: -79.3791),
            Venue(name: "Madison Square Garden", city: "New York", address: "4 Pennsylvania Plaza",
                  latitude: 40.7505, longitude: -73.9934),
        ]
        for artist in artists { context.insert(artist) }
        for venue in venues { context.insert(venue) }

        func add(
            _ artist: Int, at venue: Int, days: Int, hour: Int = 20, _ status: EventStatus,
            price: Double = 0, title: String = "", section: String = "", row: String = "", seat: String = "",
            crew: [String] = [], rating: Int = 0, notes: String = ""
        ) {
            let cal = Calendar.current
            let day = cal.date(byAdding: .day, value: days, to: .now) ?? .now
            let date = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
            let event = Event(title: title, date: date, status: status)
            context.insert(event)
            event.artist = artists[artist]
            event.venue = venues[venue]
            event.ticketPrice = price
            event.section = section
            event.row = row
            event.seat = seat
            event.companions = crew
            event.rating = rating
            event.notes = notes
        }

        // Coming up
        add(3, at: 1, days: 9, .ticketsBought, price: 72, title: "Romance Tour",
            section: "GA", crew: ["Ryan", "Maya"])
        add(0, at: 0, days: 18, hour: 19, .ticketsBought, price: 189.5, title: "North American Tour",
            section: "112", row: "F", seat: "9", crew: ["Ryan"])
        add(1, at: 3, days: 46, .ticketsBought, price: 96, section: "Floor", row: "C", seat: "14",
            crew: ["Léa", "Sam", "Jules"])
        add(4, at: 5, days: 95, .interested, title: "SOS Deluxe Tour")
        add(5, at: 5, days: 140, .interested)
        add(2, at: 4, days: 230, hour: 21, .interested, title: "Osheaga 2027", crew: ["Ryan", "Maya"])

        // History
        add(4, at: 0, days: -60, .attended, price: 145, section: "204", row: "K", seat: "3",
            crew: ["Maya"], rating: 4, notes: "Floating stage moment during Snooze. Long merch line — get there early next time.")
        add(2, at: 0, days: -150, hour: 21, .attended, price: 85, section: "Floor",
            crew: ["Ryan", "Sam"], rating: 5, notes: "Danced for two hours straight. Best sound I've heard at the Bell Centre.")
        add(3, at: 2, days: -210, .attended, price: 55, section: "GA",
            crew: ["Ryan"], rating: 5, notes: "Front row on the rail. Grian dedicated a song to Montréal.")
        add(1, at: 1, days: -380, .attended, price: 68, section: "Balcony", row: "B",
            crew: ["Léa"], rating: 4, notes: "Played three new songs. Piano solo encore.")
        add(0, at: 6, days: -420, hour: 19, .attended, price: 210, title: "The Car Tour",
            section: "107", row: "12", seat: "21", crew: ["Ryan", "Jules"], rating: 5,
            notes: "Road trip to NYC for this one. 505 closer. Worth every dollar.")
        add(5, at: 3, days: -610, .attended, price: 92, section: "118", row: "D", seat: "7",
            rating: 5, notes: "Total silence for Re: Stacks. Goosebumps.")

        try? context.save()
    }
}
