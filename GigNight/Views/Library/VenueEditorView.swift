import SwiftUI
import SwiftData
import MapKit

struct VenueEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: VenueEditorViewModel
    private let onSave: ((Venue) -> Void)?

    init(venue: Venue?, onSave: ((Venue) -> Void)? = nil) {
        _viewModel = State(initialValue: VenueEditorViewModel(venue: venue))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Venue") {
                    TextField("Name", text: $viewModel.name)
                    TextField("City", text: $viewModel.city)
                    TextField("Street address", text: $viewModel.address)
                }
                .formRow()

                Section {
                    if let coordinate = viewModel.coordinate {
                        Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 1200, longitudinalMeters: 1200)),
                            interactionModes: []) {
                            Marker(viewModel.name.isEmpty ? "Venue" : viewModel.name, coordinate: coordinate)
                                .tint(Theme.stage)
                        }
                        .frame(height: 160)
                        .listRowInsets(EdgeInsets())
                        .id("\(coordinate.latitude),\(coordinate.longitude)")
                    }
                    Button {
                        Task { await viewModel.locate() }
                    } label: {
                        HStack {
                            Label(viewModel.coordinate == nil ? "Find on Map" : "Update Pin", systemImage: "mappin.and.ellipse")
                            Spacer()
                            if viewModel.isLocating { ProgressView() }
                        }
                    }
                    .disabled(!viewModel.canLocate)
                } header: {
                    Text("Location")
                } footer: {
                    Text(viewModel.locateFailed
                         ? "Couldn't find that place. Try adding the street address or city."
                         : "Pinned venues appear on your map.")
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle(viewModel.venue == nil ? "New Venue" : "Edit Venue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let venue = viewModel.save(in: context)
                        dismiss()
                        onSave?(venue)
                    }
                    .fontWeight(.semibold)
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }
}
