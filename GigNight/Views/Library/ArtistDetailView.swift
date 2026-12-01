import SwiftUI
import SwiftData

struct ArtistDetailView: View {
    @Bindable var artist: Artist
    @State private var showingEditor = false
    @State private var showingNewEvent = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PosterHeader(color: artist.color, seed: artist.seed, imageData: artist.artworkData, height: 400) {
                    VStack(alignment: .leading, spacing: 6) {
                        if !artist.genre.isEmpty {
                            Text(artist.genre.uppercased())
                                .font(.mono(11, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Text(artist.name.uppercased())
                            .font(.poster(76))
                            .lineLimit(2)
                            .minimumScaleFactor(0.4)
                            .foregroundStyle(Theme.text)
                    }
                }

                VStack(alignment: .leading, spacing: 30) {
                    HStack(spacing: 10) {
                        StatBlock(label: "Seen live", value: "\(artist.attendedCount)")
                        StatBlock(label: "Upcoming", value: "\(artist.upcomingEvents.count)")
                        StatBlock(label: "Avg rating", value: artist.averageRating.map { String(format: "%.1f", $0) } ?? "—")
                    }

                    PreshowPlaylistSection(artistName: artist.name, title: "Top songs", tint: artist.color)

                    EventList(title: "Upcoming", events: artist.upcomingEvents,
                              emptyMessage: "No upcoming shows saved.") {
                        showingNewEvent = true
                    }

                    if !artist.pastEvents.isEmpty {
                        EventList(title: "History", events: artist.pastEvents)
                    }

                    if !artist.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("Notes")
                            Text(artist.notes)
                                .font(.system(size: 15))
                                .foregroundStyle(Theme.textSecondary)
                                .cardStyle()
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 48)
            }
        }
        .scrollIndicators(.hidden)
        .background(Theme.ink.ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { showingNewEvent = true } label: { Image(systemName: "plus") }
                Button("Edit") { showingEditor = true }
            }
        }
        .sheet(isPresented: $showingEditor) {
            ArtistEditorView(artist: artist)
        }
        .task { await ArtworkService.shared.ensureArtwork(for: artist) }
        .sheet(isPresented: $showingNewEvent) {
            EventEditorView(artist: artist)
        }
    }
}

/// A titled stack of ticket stubs, shared by the artist and venue screens.
struct EventList: View {
    let title: String
    let events: [Event]
    var emptyMessage: String? = nil
    var onAdd: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionLabel(title)
                Spacer()
                if let onAdd {
                    Button(action: onAdd) {
                        Label("Add show", systemImage: "plus")
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
            }
            if events.isEmpty, let emptyMessage {
                Text(emptyMessage)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .cardStyle()
            } else {
                ForEach(events) { event in
                    NavigationLink(value: event) {
                        TicketStubCard(event: event)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }
}
