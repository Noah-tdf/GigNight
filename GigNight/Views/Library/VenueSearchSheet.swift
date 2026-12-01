import SwiftUI
import SwiftData
import MapKit

/// Live Apple Maps search that turns a result into a pinned venue.
struct VenueSearchSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var venues: [Venue]

    var onPick: (Venue) -> Void = { _ in }

    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var isSearching = false
    @State private var showingManual = false

    var body: some View {
        NavigationStack {
            List {
                if query.trimmed.count < 2 {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Search for an arena, club or festival grounds.")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .listRowBackground(Color.clear)
                } else if results.isEmpty, !isSearching {
                    Text("No places found.")
                        .foregroundStyle(Theme.textSecondary)
                        .listRowBackground(Color.clear)
                }

                ForEach(results, id: \.self) { item in
                    Button { pick(item) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(Theme.stage)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name ?? "Unknown place")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text(subtitle(for: item))
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .listRowBackground(Theme.surface)
                }

                Section {
                    Button {
                        showingManual = true
                    } label: {
                        Label("Add venue manually", systemImage: "square.and.pencil")
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .overlay {
                if isSearching, results.isEmpty { ProgressView() }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Venue name or address")
            .task(id: query) { await search() }
            .navigationTitle("Find a Venue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showingManual) {
                VenueEditorView(venue: nil) { venue in
                    onPick(venue)
                    dismiss()
                }
            }
        }
    }

    private func subtitle(for item: MKMapItem) -> String {
        let p = item.placemark
        let street = [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " ")
        return [street, p.locality, p.administrativeArea].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private func search() async {
        let text = query.trimmed
        guard text.count >= 2 else {
            results = []
            return
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }

        isSearching = true
        defer { isSearching = false }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.resultTypes = [.pointOfInterest, .address]
        let response = try? await MKLocalSearch(request: request).start()
        guard !Task.isCancelled else { return }
        results = response?.mapItems ?? []
    }

    private func pick(_ item: MKMapItem) {
        let name = item.name ?? "New Venue"
        let p = item.placemark

        if let existing = venues.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame && $0.city == (p.locality ?? "") }) {
            onPick(existing)
            dismiss()
            return
        }

        let venue = Venue(
            name: name,
            city: p.locality ?? "",
            address: [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " "),
            latitude: p.coordinate.latitude,
            longitude: p.coordinate.longitude
        )
        context.insert(venue)
        try? context.save()
        onPick(venue)
        dismiss()
    }
}
