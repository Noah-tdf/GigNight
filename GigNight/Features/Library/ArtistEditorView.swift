import SwiftUI
import SwiftData

struct ArtistEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let artist: Artist?
    private let onSave: ((Artist) -> Void)?

    @State private var name: String
    @State private var genre: String
    @State private var colorHex: String
    @State private var notes: String
    @State private var previewSeed = UUID().stableSeed

    init(artist: Artist?, onSave: ((Artist) -> Void)? = nil) {
        self.artist = artist
        self.onSave = onSave
        _name = State(initialValue: artist?.name ?? "")
        _genre = State(initialValue: artist?.genre ?? "")
        _colorHex = State(initialValue: artist?.colorHex ?? ArtistPalette.random)
        _notes = State(initialValue: artist?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .bottomLeading) {
                        PosterArt(color: Color(hex: colorHex), seed: artist?.seed ?? previewSeed)
                        LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
                        Text((name.trimmed.isEmpty ? "Artist name" : name).uppercased())
                            .font(.poster(44))
                            .foregroundStyle(Theme.paper)
                            .lineLimit(2)
                            .minimumScaleFactor(0.5)
                            .padding(18)
                    }
                    .frame(height: 180)
                    .listRowInsets(EdgeInsets())
                    .animation(.snappy, value: colorHex)
                }

                Section("Artist") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Genre", text: $genre)
                        .textInputAutocapitalization(.words)
                }
                .formRow()

                Section("Poster color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 14) {
                        ForEach(ArtistPalette.colors, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Theme.text, lineWidth: colorHex == hex ? 2.5 : 0)
                                        .padding(-5)
                                )
                                .onTapGesture { colorHex = hex }
                                .accessibilityAddTraits(.isButton)
                        }
                    }
                    .padding(.vertical, 10)
                    .sensoryFeedback(.selection, trigger: colorHex)
                }
                .formRow()

                Section("Notes") {
                    TextField("Favorite album, songs to hear live…", text: $notes, axis: .vertical)
                        .lineLimit(2...6)
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle(artist == nil ? "New Artist" : "Edit Artist")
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

    private func save() {
        let target: Artist
        if let artist {
            target = artist
        } else {
            target = Artist(name: name.trimmed)
            context.insert(target)
        }
        target.name = name.trimmed
        target.genre = genre.trimmed
        target.colorHex = colorHex
        target.notes = notes.trimmed
        try? context.save()
        onSave?(target)
        dismiss()
    }
}
