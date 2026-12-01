import SwiftUI
import SwiftData
import MapKit

/// Live Apple Maps search that turns a result into a pinned venue.
struct VenueSearchSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = VenueSearchViewModel()
    @State private var showingManual = false

    var onPick: (Venue) -> Void = { _ in }

    var body: some View {
        NavigationStack {
            List {
                if viewModel.showsHint {
                    Text("Search for an arena, club or festival grounds.")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textSecondary)
                        .listRowBackground(Color.clear)
                } else if viewModel.showsNoResults {
                    Text("No places found.")
                        .foregroundStyle(Theme.textSecondary)
                        .listRowBackground(Color.clear)
                }

                ForEach(viewModel.results, id: \.self) { item in
                    Button {
                        onPick(viewModel.venue(for: item, in: context))
                        dismiss()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(Theme.stage)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name ?? "Unknown place")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text(viewModel.subtitle(for: item))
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
                if viewModel.isSearching, viewModel.results.isEmpty { ProgressView() }
            }
            .searchable(text: $viewModel.query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Venue name or address")
            .task(id: viewModel.query) { await viewModel.search() }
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
}
