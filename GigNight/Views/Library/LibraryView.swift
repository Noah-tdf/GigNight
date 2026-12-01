import SwiftUI
import SwiftData

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Artist.name) private var artists: [Artist]
    @Query(sort: \Venue.name) private var venues: [Venue]
    @State private var viewModel = LibraryViewModel()

    var body: some View {
        NavigationStack {
            List {
                Picker("Show", selection: $viewModel.segment.animation(.snappy)) {
                    ForEach(LibraryViewModel.Segment.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 12, trailing: 20))

                switch viewModel.segment {
                case .artists:
                    let filteredArtists = viewModel.filteredArtists(artists)
                    if filteredArtists.isEmpty {
                        emptyRow(icon: "music.mic", title: viewModel.search.isEmpty ? "No artists yet" : "No matches",
                                 message: "Artists you add show up here with every show you've saved.")
                    }
                    ForEach(filteredArtists) { artist in
                        NavigationLink(value: artist) { ArtistRow(artist: artist) }
                            .listRowBackground(Theme.ink)
                            .listRowSeparatorTint(Theme.line)
                    }
                    .onDelete { offsets in
                        let doomed = offsets.map { filteredArtists[$0] }
                        withAnimation { viewModel.delete(doomed, in: context) }
                    }

                case .venues:
                    let filteredVenues = viewModel.filteredVenues(venues)
                    if filteredVenues.isEmpty {
                        emptyRow(icon: "building.columns", title: viewModel.search.isEmpty ? "No venues yet" : "No matches",
                                 message: "Search Apple Maps for a venue to pin it on your map.")
                    }
                    ForEach(filteredVenues) { venue in
                        NavigationLink(value: venue) { VenueRow(venue: venue) }
                            .listRowBackground(Theme.ink)
                            .listRowSeparatorTint(Theme.line)
                    }
                    .onDelete { offsets in
                        let doomed = offsets.map { filteredVenues[$0] }
                        withAnimation { viewModel.delete(doomed, in: context) }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.ink.ignoresSafeArea())
            .navigationTitle("Library")
            .searchable(text: $viewModel.search, prompt: viewModel.searchPrompt)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New Artist", systemImage: "music.mic") { viewModel.showingNewArtist = true }
                        Button("Add Venue", systemImage: "mappin.and.ellipse") { viewModel.showingVenueSearch = true }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
            }
            .gigDestinations()
            .sheet(isPresented: $viewModel.showingNewArtist) {
                ArtistEditorView(artist: nil)
            }
            .sheet(isPresented: $viewModel.showingVenueSearch) {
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
                if artist.artworkData != nil {
                    ArtworkBackdrop(data: artist.artworkData, color: artist.color, seed: artist.seed, tint: 0)
                }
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
