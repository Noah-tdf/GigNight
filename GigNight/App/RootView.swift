import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("hasSeededSampleData") private var hasSeeded = false
    @State private var tab: AppTab = .lineup

    enum AppTab: Hashable {
        case lineup, discover, map, stats, library
    }

    init() {
        let appearance = UINavigationBar.appearance()
        appearance.largeTitleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 40, weight: .black, width: .compressed)
        ]
        appearance.titleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 19, weight: .heavy, width: .compressed)
        ]
    }

    var body: some View {
        TabView(selection: $tab) {
            LineupView()
                .tabItem { Label("Lineup", systemImage: "ticket") }
                .tag(AppTab.lineup)

            DiscoverView()
                .tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }
                .tag(AppTab.discover)

            VenueMapView()
                .tabItem { Label("Map", systemImage: "map") }
                .tag(AppTab.map)

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.xaxis") }
                .tag(AppTab.stats)

            LibraryView()
                .tabItem { Label("Library", systemImage: "music.mic") }
                .tag(AppTab.library)
        }
        .task {
            if !hasSeeded {
                hasSeeded = true
                let count = (try? context.fetchCount(FetchDescriptor<Event>())) ?? 0
                if count == 0 { SampleData.seed(into: context) }
            }
            // Fetch album artwork for any artist that doesn't have it yet.
            await ArtworkService.shared.syncMissing(in: context)
        }
    }
}

extension View {
    /// Every navigation stack in the app can push any of the three core models.
    func gigDestinations() -> some View {
        navigationDestination(for: Event.self) { EventDetailView(event: $0) }
            .navigationDestination(for: Artist.self) { ArtistDetailView(artist: $0) }
            .navigationDestination(for: Venue.self) { VenueDetailView(venue: $0) }
    }
}
