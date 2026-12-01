import SwiftUI
import SwiftData
import MapKit

struct VenueEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let venue: Venue?
    private let onSave: ((Venue) -> Void)?

    @State private var name: String
    @State private var city: String
    @State private var address: String
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var isLocating = false
    @State private var locateFailed = false

    init(venue: Venue?, onSave: ((Venue) -> Void)? = nil) {
        self.venue = venue
        self.onSave = onSave
        _name = State(initialValue: venue?.name ?? "")
        _city = State(initialValue: venue?.city ?? "")
        _address = State(initialValue: venue?.address ?? "")
        _latitude = State(initialValue: venue?.latitude)
        _longitude = State(initialValue: venue?.longitude)
    }

    private var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Venue") {
                    TextField("Name", text: $name)
                    TextField("City", text: $city)
                    TextField("Street address", text: $address)
                }
                .formRow()

                Section {
                    if let coordinate {
                        Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 1200, longitudinalMeters: 1200)),
                            interactionModes: []) {
                            Marker(name.isEmpty ? "Venue" : name, coordinate: coordinate)
                                .tint(Theme.stage)
                        }
                        .frame(height: 160)
                        .listRowInsets(EdgeInsets())
                        .id("\(coordinate.latitude),\(coordinate.longitude)")
                    }
                    Button {
                        Task { await locate() }
                    } label: {
                        HStack {
                            Label(coordinate == nil ? "Find on Map" : "Update Pin", systemImage: "mappin.and.ellipse")
                            Spacer()
                            if isLocating { ProgressView() }
                        }
                    }
                    .disabled(name.trimmed.isEmpty && address.trimmed.isEmpty)
                } header: {
                    Text("Location")
                } footer: {
                    if locateFailed {
                        Text("Couldn't find that place. Try adding the street address or city.")
                    } else {
                        Text("Pinned venues appear on your map.")
                    }
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle(venue == nil ? "New Venue" : "Edit Venue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(name.trimmed.isEmpty)
                }
            }
        }
    }

    private func locate() async {
        isLocating = true
        locateFailed = false
        defer { isLocating = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = [name, address, city].map(\.trimmed).filter { !$0.isEmpty }.joined(separator: ", ")
        guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else {
            locateFailed = true
            return
        }
        let placemark = item.placemark
        withAnimation {
            latitude = placemark.coordinate.latitude
            longitude = placemark.coordinate.longitude
        }
        if city.trimmed.isEmpty { city = placemark.locality ?? "" }
        if address.trimmed.isEmpty {
            address = [placemark.subThoroughfare, placemark.thoroughfare].compactMap { $0 }.joined(separator: " ")
        }
    }

    private func save() {
        let target: Venue
        if let venue {
            target = venue
        } else {
            target = Venue(name: name.trimmed)
            context.insert(target)
        }
        target.name = name.trimmed
        target.city = city.trimmed
        target.address = address.trimmed
        target.latitude = latitude
        target.longitude = longitude
        try? context.save()
        dismiss()
        onSave?(target)
    }
}
