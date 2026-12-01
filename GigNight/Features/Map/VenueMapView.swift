import SwiftUI
import SwiftData
import MapKit

struct VenueMapView: View {
    @Query(sort: \Venue.name) private var venues: [Venue]
    @State private var position: MapCameraPosition = .automatic
    @State private var selectedID: UUID?

    private var mapped: [Venue] { venues.filter { $0.coordinate != nil } }
    private var selected: Venue? { mapped.first { $0.id == selectedID } }
    private var totalShows: Int { mapped.reduce(0) { $0 + $1.events.count } }

    var body: some View {
        NavigationStack {
            Map(position: $position, selection: $selectedID) {
                ForEach(mapped) { venue in
                    if let coordinate = venue.coordinate {
                        Annotation(venue.name, coordinate: coordinate, anchor: .bottom) {
                            VenuePin(count: venue.events.count, isSelected: venue.id == selectedID)
                        }
                        .annotationTitles(.hidden)
                        .tag(venue.id)
                    }
                }
            }
            .onChange(of: selectedID) { _, id in
                guard let venue = mapped.first(where: { $0.id == id }), let coordinate = venue.coordinate else { return }
                withAnimation(.snappy) {
                    position = .camera(MapCamera(centerCoordinate: coordinate, distance: 3500, pitch: 45))
                }
            }
            .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls {
                MapCompass()
                MapScaleView()
            }
            .overlay(alignment: .topLeading) { header }
            .overlay {
                if mapped.isEmpty {
                    ContentUnavailableView(
                        "No venues on the map",
                        systemImage: "map",
                        description: Text("Add a venue from Apple Maps search in your Library to pin it here.")
                    )
                    .background(.ultraThinMaterial)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let selected {
                    VenueCard(venue: selected) {
                        withAnimation(.snappy) { selectedID = nil }
                    }
                    .id(selected.id)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .gigDestinations()
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text("VENUES")
                    .font(.mono(10, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(Theme.textTertiary)
                Text("\(mapped.count) places · \(totalShows) shows")
                    .font(.poster(20, weight: .heavy))
                    .foregroundStyle(Theme.text)
            }
            if selectedID != nil {
                Button {
                    withAnimation(.snappy) {
                        selectedID = nil
                        position = .automatic
                    }
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.text)
                }
                .padding(.leading, 6)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.leading, 16)
        .padding(.top, 8)
    }
}

struct VenuePin: View {
    let count: Int
    let isSelected: Bool

    var body: some View {
        let fill = isSelected ? Theme.paper : Theme.stage
        VStack(spacing: -1) {
            Text("\(count)")
                .font(.poster(19))
                .foregroundStyle(Theme.paperInk)
                .frame(minWidth: 34, minHeight: 34)
                .padding(.horizontal, 3)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(fill))
            DownTriangle()
                .fill(fill)
                .frame(width: 12, height: 7)
        }
        .scaleEffect(isSelected ? 1.2 : 1, anchor: .bottom)
        .shadow(color: .black.opacity(0.45), radius: 6, y: 3)
        .animation(.snappy, value: isSelected)
    }
}

private struct VenueCard: View {
    let venue: Venue
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    if !venue.city.isEmpty {
                        Text(venue.city.uppercased())
                            .font(.mono(10, weight: .bold))
                            .tracking(1.8)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    Text(venue.name.uppercased())
                        .font(.poster(32))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Theme.raised))
                }
            }

            if let next = venue.upcomingEvents.first {
                NavigationLink(value: next) {
                    HStack(spacing: 12) {
                        VStack(spacing: 0) {
                            Text(next.date.gnMonth)
                                .font(.mono(9, weight: .bold))
                            Text(next.date.gnDay)
                                .font(.poster(24))
                        }
                        .foregroundStyle(Theme.paperInk)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(next.color))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("NEXT HERE")
                                .font(.mono(9, weight: .bold))
                                .tracking(1.4)
                                .foregroundStyle(Theme.textTertiary)
                            Text(next.displayName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.text)
                        }
                        Spacer()
                        StatusPill(status: next.status)
                    }
                }
                .buttonStyle(.plain)
            } else {
                Text(venue.pastEvents.isEmpty
                     ? "No shows saved here yet."
                     : venue.pastEvents.count == 1 ? "1 show in your history here." : "\(venue.pastEvents.count) shows in your history here.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
            }

            NavigationLink(value: venue) {
                Text("Open venue")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(Theme.stage))
            }
            .buttonStyle(PressableStyle())
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Theme.line))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }
}
