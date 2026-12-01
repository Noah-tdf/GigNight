import SwiftUI
import SwiftData

@main
struct GigNightApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Theme.stage)
        }
        .modelContainer(for: [Event.self, Artist.self, Venue.self, EventPhoto.self])
    }
}
