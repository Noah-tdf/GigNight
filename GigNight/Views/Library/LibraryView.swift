import SwiftUI
import SwiftData

struct LibraryView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case artists = "Artists"
        case venues = "Venues"
        var id: Self { self }
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \Artist.name) private var artists: [Artist]
    @Query(sort: \Venue.name) private var venues: [Venue]

    @State private var segment: Segment = .artists
    @State private var search = ""
    @State private var showingNewArtist = false
    @State private var showingVenueSearch = false

    private var filteredArtists: [Artist] {
        let query = search.trimmed
        guard !query.isEmpty else { return artists }
        return artists.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.genre.localizedCaseInsensitiveContains(query) }
    }

    private var filteredVenues: [Venue] {
        let query = search.trimmed
        guard !query.isEmpty else { return venues }
        return venues.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.city.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Show", selection: $segment.animation(.snappy)) {
                    ForEach(Segment.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 12, trailing: 20))

                switch segment {
                case .artists:
                    if filteredArtists.isEmpty {
                        emptyRow(icon: "music.mic", title: search.isEmpty ? "No artists yet" : "No matches",
                                 message: "Artists you add show up here with every show you've saved.")
                    }
                    ForEach(filteredArtists) { artist in
                        NavigationLink(value: artist) { ArtistRow(artist: artist) }
                            .listRowBackground(Theme.ink)
                            .listRowSeparatorTint(Theme.line)
                    }
                    .onDelete { offsets in
                        let doomed = offsets.map { filteredArtists[$0] }
                        withAnimation { doomed.forEach(context.delete) }
                    }

                case .venues:
                    if filteredVenues.isEmpty {
                        emptyRow(icon: "building.columns", title: search.isEmpty ? "No venues yet" : "No matches",
                                 message: "Search Apple Maps for a venue to pin it on your map.")
                    }
                    ForEach(filteredVenues) { venue in
                        NavigationLink(value: venue) { VenueRow(venue: venue) }
                            .listRowBackground(Theme.ink)
                            .listRowSeparatorTint(Theme.line)
                    }
                    .onDelete { offsets in
                        let doomed = offsets.map { filteredVenues[$0] }
                        withAnimation { doomed.forEach(context.delete) }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.ink.ignoresSafeArea())
            .navigationTitle("Library")
            .searchable(text: $search, prompt: segment == .artists ? "Search artists or genres" : "Search venues or cities")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New Artist", systemImage: "music.mic") { showingNewArtist = true }
                        Button("Add Venue", systemImage: "mappin.and.ellipse") { showingVenueSearch = true }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
            }
            .gigDestinations()
            .sheet(isPresented: $showingNewArtist) {
                ArtistEditorView(artist: nil)
            }
            .sheet(isPresented: $showingVenueSearch) {
                VenueSearchSheet()
            }
        }
    }

    private func emptyRow(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
            Text(title)
                .font(.poster(26))
                .foregroundStyle(Theme.text)
            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

struct ArtistRow: View {
    let artist: Artist

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                PosterArt(color: artist.color, seed: artist.seed, grain: false)
                Text(artist.initials)
                    .font(.poster(22))
                    .foregroundStyle(Theme.paperInk)
            }
            .frame(width: 54, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(artist.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 8)

            if let next = artist.upcomingEvents.first {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("NEXT")
                        .font(.mono(9, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(Theme.textTertiary)
                    Text(next.date.formatted(.dateTime.month(.abbreviated).day()).uppercased())
                        .font(.mono(12, weight: .bold))
                        .foregroundStyle(artist.color)
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var caption: String {
        let count = artist.events.count
        let shows = count == 1 ? "1 show" : "\(count) shows"
        return artist.genre.isEmpty ? shows : "\(artist.genre) · \(shows)"
    }
}

struct VenueRow: View {
    let venue: Venue

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "building.columns.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.sky)
                .frame(width: 54, height: 54)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Theme.sky.opacity(0.14)))

            VStack(alignment: .leading, spacing: 3) {
                Text(venue.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 8)

            if venue.coordinate != nil {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.vertical, 6)
    }

    private var caption: String {
        let count = venue.events.count
        let shows = count == 1 ? "1 show" : "\(count) shows"
        return venue.city.isEmpty ? shows : "\(venue.city) · \(shows)"
    }
}
