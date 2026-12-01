import SwiftUI
import SwiftData

/// Sheet wrapper: the editor form inside its own navigation stack.
struct EventEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: EventEditorViewModel

    init(event: Event? = nil, artist: Artist? = nil, venue: Venue? = nil, draft: EventDraft? = nil) {
        _viewModel = State(initialValue: EventEditorViewModel(event: event, artist: artist, venue: venue, draft: draft))
    }

    var body: some View {
        NavigationStack {
            EventEditorForm(viewModel: viewModel) { _ in dismiss() }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
    }
}

/// The form itself, reusable inside other flows (Smart Add pushes it after the AI step).
struct EventEditorForm: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Artist.name) private var artists: [Artist]
    @Query(sort: \Venue.name) private var venues: [Venue]
    @Bindable var viewModel: EventEditorViewModel
    let onSaved: (Event) -> Void

    @State private var showingNewArtist = false
    @State private var showingVenueSearch = false

    var body: some View {
        Form {
            if let data = viewModel.ticketImage {
                Section {
                    HStack(spacing: 14) {
                        DataThumbnail(data: data)
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Ticket attached")
                                .font(.system(size: 15, weight: .semibold))
                            Text("The scanned image is saved with this show.")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
                .formRow()
            }

            Section {
                Picker("Artist", selection: $viewModel.artist) {
                    Text(viewModel.newArtistName.isEmpty ? "Choose…" : "New artist").tag(Artist?.none)
                    ForEach(artists) { artist in
                        Text(artist.name).tag(Artist?.some(artist))
                    }
                }
                if viewModel.artist == nil {
                    TextField("Or type a new artist", text: $viewModel.newArtistName)
                        .textInputAutocapitalization(.words)
                }
                Button {
                    showingNewArtist = true
                } label: {
                    Label("New Artist with Details", systemImage: "plus.circle.fill")
                }
                TextField("Tour or festival name (optional)", text: $viewModel.title)
            } header: {
                Text("Who")
            }
            .formRow()

            Section {
                Picker("Venue", selection: $viewModel.venue) {
                    Text(viewModel.newVenueName.isEmpty ? "Choose…" : "New venue").tag(Venue?.none)
                    ForEach(venues) { venue in
                        Text(venue.city.isEmpty ? venue.name : "\(venue.name), \(venue.city)")
                            .tag(Venue?.some(venue))
                    }
                }
                if viewModel.venue == nil {
                    TextField("Or type a new venue", text: $viewModel.newVenueName)
                        .textInputAutocapitalization(.words)
                    if !viewModel.newVenueName.isEmpty {
                        TextField("City", text: $viewModel.newVenueCity)
                    }
                }
                Button {
                    showingVenueSearch = true
                } label: {
                    Label("Find a Venue on Maps", systemImage: "magnifyingglass.circle.fill")
                }
                DatePicker("Date & time", selection: $viewModel.date)
            } header: {
                Text("Where & when")
            }
            .formRow()

            Section {
                Picker("Status", selection: $viewModel.status) {
                    ForEach(EventStatus.allCases) { status in
                        Text(status.short).tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
            } header: {
                Text("Status")
            }
            .formRow()

            Section {
                HStack {
                    Text("Price paid")
                    Spacer()
                    TextField("0.00", text: $viewModel.priceText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.mono(16, weight: .semibold))
                        .frame(maxWidth: 140)
                }
                HStack(spacing: 16) {
                    seatField("Section", text: $viewModel.section)
                    seatField("Row", text: $viewModel.row)
                    seatField("Seat", text: $viewModel.seat)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Ticket")
            }
            .formRow()

            Section {
                ForEach(viewModel.companions, id: \.self) { name in
                    Label(name, systemImage: "person.fill")
                }
                .onDelete { viewModel.removeCompanions(at: $0) }

                HStack {
                    TextField("Add a friend", text: $viewModel.companionDraft)
                        .submitLabel(.done)
                        .onSubmit { withAnimation { viewModel.addCompanion() } }
                    Button {
                        withAnimation { viewModel.addCompanion() }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                    }
                    .disabled(viewModel.companionDraft.trimmed.isEmpty)
                }
            } header: {
                Text("Who's coming")
            }
            .formRow()

            Section {
                Picker("Remind me", selection: $viewModel.reminder) {
                    ForEach(ReminderOption.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
            } header: {
                Text("Reminder")
            } footer: {
                Text("You'll get a notification on this device before the show.")
            }
            .formRow()

            Section {
                TextField("Anything to remember", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(2...6)
            } header: {
                Text("Notes")
            }
            .formRow()
        }
        .scrollContentBackground(.hidden)
        .background(Theme.ink)
        .navigationTitle(viewModel.isNew ? "New Show" : "Edit Show")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let event = viewModel.save(in: context)
                    onSaved(event)
                }
                .fontWeight(.semibold)
                .disabled(!viewModel.canSave)
            }
        }
        .onAppear { viewModel.resolveDraft(artists: artists, venues: venues) }
        .sheet(isPresented: $showingNewArtist) {
            ArtistEditorView(artist: nil) { viewModel.artist = $0 }
        }
        .sheet(isPresented: $showingVenueSearch) {
            VenueSearchSheet { viewModel.venue = $0 }
        }
    }

    private func seatField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(.mono(9, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(Theme.textTertiary)
            TextField("—", text: text)
                .font(.mono(17, weight: .semibold))
                .textInputAutocapitalization(.characters)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
