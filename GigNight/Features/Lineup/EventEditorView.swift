import SwiftUI
import SwiftData

struct EventEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Artist.name) private var artists: [Artist]
    @Query(sort: \Venue.name) private var venues: [Venue]

    private let event: Event?

    @State private var artist: Artist?
    @State private var venue: Venue?
    @State private var title: String
    @State private var date: Date
    @State private var status: EventStatus
    @State private var priceText: String
    @State private var section: String
    @State private var row: String
    @State private var seat: String
    @State private var companions: [String]
    @State private var companionDraft = ""
    @State private var reminder: ReminderOption
    @State private var notes: String

    @State private var showingNewArtist = false
    @State private var showingVenueSearch = false

    init(event: Event? = nil, artist presetArtist: Artist? = nil, venue presetVenue: Venue? = nil) {
        self.event = event
        _artist = State(initialValue: event?.artist ?? presetArtist)
        _venue = State(initialValue: event?.venue ?? presetVenue)
        _title = State(initialValue: event?.title ?? "")
        _date = State(initialValue: event?.date ?? Self.defaultDate)
        _status = State(initialValue: event?.status ?? .interested)
        let price = event?.ticketPrice ?? 0
        _priceText = State(initialValue: price > 0 ? price.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) : "")
        _section = State(initialValue: event?.section ?? "")
        _row = State(initialValue: event?.row ?? "")
        _seat = State(initialValue: event?.seat ?? "")
        _companions = State(initialValue: event?.companions ?? [])
        _reminder = State(initialValue: ReminderOption(rawValue: event?.reminderMinutes ?? ReminderOption.day.rawValue) ?? .none)
        _notes = State(initialValue: event?.notes ?? "")
    }

    private static var defaultDate: Date {
        let cal = Calendar.current
        let day = cal.date(byAdding: .day, value: 14, to: .now) ?? .now
        return cal.date(bySettingHour: 20, minute: 0, second: 0, of: day) ?? day
    }

    private var canSave: Bool {
        artist != nil || !title.trimmed.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Artist", selection: $artist) {
                        Text("Choose…").tag(Artist?.none)
                        ForEach(artists) { artist in
                            Text(artist.name).tag(Artist?.some(artist))
                        }
                    }
                    Button {
                        showingNewArtist = true
                    } label: {
                        Label("New Artist", systemImage: "plus.circle.fill")
                    }
                    TextField("Tour or festival name (optional)", text: $title)
                } header: {
                    Text("Who")
                }
                .formRow()

                Section {
                    Picker("Venue", selection: $venue) {
                        Text("Choose…").tag(Venue?.none)
                        ForEach(venues) { venue in
                            Text(venue.city.isEmpty ? venue.name : "\(venue.name), \(venue.city)")
                                .tag(Venue?.some(venue))
                        }
                    }
                    Button {
                        showingVenueSearch = true
                    } label: {
                        Label("Find a Venue", systemImage: "magnifyingglass.circle.fill")
                    }
                    DatePicker("Date & time", selection: $date)
                } header: {
                    Text("Where & when")
                }
                .formRow()

                Section {
                    Picker("Status", selection: $status) {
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
                        TextField("0.00", text: $priceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.mono(16, weight: .semibold))
                            .frame(maxWidth: 140)
                    }
                    HStack(spacing: 16) {
                        seatField("Section", text: $section)
                        seatField("Row", text: $row)
                        seatField("Seat", text: $seat)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Ticket")
                }
                .formRow()

                Section {
                    ForEach(companions, id: \.self) { name in
                        Label(name, systemImage: "person.fill")
                    }
                    .onDelete { companions.remove(atOffsets: $0) }

                    HStack {
                        TextField("Add a friend", text: $companionDraft)
                            .submitLabel(.done)
                            .onSubmit(addCompanion)
                        Button(action: addCompanion) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 20))
                        }
                        .disabled(companionDraft.trimmed.isEmpty)
                    }
                } header: {
                    Text("Who's coming")
                }
                .formRow()

                Section {
                    Picker("Remind me", selection: $reminder) {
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
                    TextField("Anything to remember", text: $notes, axis: .vertical)
                        .lineLimit(2...6)
                } header: {
                    Text("Notes")
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle(event == nil ? "New Show" : "Edit Show")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingNewArtist) {
                ArtistEditorView(artist: nil) { artist = $0 }
            }
            .sheet(isPresented: $showingVenueSearch) {
                VenueSearchSheet { venue = $0 }
            }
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

    private func addCompanion() {
        let name = companionDraft.trimmed
        guard !name.isEmpty else { return }
        if !companions.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
            withAnimation { companions.append(name) }
        }
        companionDraft = ""
    }

    private func save() {
        addCompanion()

        let target: Event
        if let event {
            target = event
        } else {
            target = Event()
            context.insert(target)
        }
        target.artist = artist
        target.venue = venue
        target.title = title.trimmed
        target.date = date
        target.status = status
        let cleanedPrice = priceText.replacingOccurrences(of: ",", with: ".").filter { "0123456789.".contains($0) }
        target.ticketPrice = Double(cleanedPrice) ?? 0
        target.section = section.trimmed
        target.row = row.trimmed
        target.seat = seat.trimmed
        target.companions = companions
        target.reminderMinutes = reminder.rawValue
        target.notes = notes.trimmed
        try? context.save()

        Task { await ReminderService.sync(target) }
        dismiss()
    }
}
