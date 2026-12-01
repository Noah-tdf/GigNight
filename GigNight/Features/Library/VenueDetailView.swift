import SwiftUI
import SwiftData
import MapKit

struct VenueDetailView: View {
    @Bindable var venue: Venue
    @Environment(\.openURL) private var openURL
    @State private var showingEditor = false
    @State private var showingNewEvent = false

    private var spentHere: Double {
        venue.events.filter { $0.status != .interested }.reduce(0) { $0 + $1.ticketPrice }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                VStack(alignment: .leading, spacing: 30) {
                    HStack(spacing: 10) {
                        StatBlock(label: "Shows", value: "\(venue.events.count)")
                        StatBlock(label: "Upcoming", value: "\(venue.upcomingEvents.count)")
                        StatBlock(label: "Spent here", value: Money.compact(spentHere))
                    }

                    if let url = venue.mapsURL {
                        VStack(spacing: 0) {
                            Button { openURL(url) } label: {
                                InfoRow(icon: "arrow.triangle.turn.up.right.diamond.fill", tint: Theme.sage,
                                        title: "Directions",
                                        subtitle: venue.fullAddress.isEmpty ? nil : venue.fullAddress)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
                    }

                    EventList(title: "Upcoming here", events: venue.upcomingEvents,
                              emptyMessage: "Nothing booked here yet.") {
                        showingNewEvent = true
                    }

                    if !venue.pastEvents.isEmpty {
                        EventList(title: "Been here for", events: venue.pastEvents)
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
            VenueEditorView(venue: venue)
        }
        .sheet(isPresented: $showingNewEvent) {
            EventEditorView(venue: venue)
        }
    }

    private var header: some View {
        ZStack(alignment: .bottomLeading) {
            if let coordinate = venue.coordinate {
                Map(initialPosition: .camera(MapCamera(centerCoordinate: coordinate, distance: 1800, pitch: 55)),
                    interactionModes: []) {
                    Annotation(venue.name, coordinate: coordinate, anchor: .bottom) {
                        VenuePin(count: venue.events.count, isSelected: true)
                    }
                    .annotationTitles(.hidden)
                }
                .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
                .id(coordinate.latitude + coordinate.longitude)
            } else {
                PosterArt(color: Theme.sky, seed: venue.seed)
            }

            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.35),
                    .init(color: Theme.ink.opacity(0.8), location: 0.8),
                    .init(color: Theme.ink, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 6) {
                if !venue.city.isEmpty {
                    Text(venue.city.uppercased())
                        .font(.mono(11, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Theme.textSecondary)
                }
                Text(venue.name.uppercased())
                    .font(.poster(66))
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(height: 380)
    }
}
