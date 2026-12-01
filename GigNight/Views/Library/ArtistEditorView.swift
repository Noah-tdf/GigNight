import SwiftUI
import SwiftData

struct ArtistEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ArtistEditorViewModel
    private let onSave: ((Artist) -> Void)?

    init(artist: Artist?, onSave: ((Artist) -> Void)? = nil) {
        _viewModel = State(initialValue: ArtistEditorViewModel(artist: artist))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .bottomLeading) {
                        ArtworkBackdrop(
                            data: viewModel.artist?.artworkData,
                            color: Color(hex: viewModel.colorHex),
                            seed: viewModel.artist?.seed ?? viewModel.previewSeed
                        )
                        LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .center, endPoint: .bottom)
                        Text((viewModel.name.trimmed.isEmpty ? "Artist name" : viewModel.name).uppercased())
                            .font(.poster(44))
                            .foregroundStyle(Theme.paper)
                            .lineLimit(2)
                            .minimumScaleFactor(0.5)
                            .padding(18)
                    }
                    .frame(height: 180)
                    .listRowInsets(EdgeInsets())
                    .animation(.snappy, value: viewModel.colorHex)
                } footer: {
                    Text("Album artwork is fetched automatically from iTunes when you save.")
                }

                Section("Artist") {
                    TextField("Name", text: $viewModel.name)
                        .textInputAutocapitalization(.words)
                    TextField("Genre (auto-filled if empty)", text: $viewModel.genre)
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
                                        .strokeBorder(Theme.text, lineWidth: viewModel.colorHex == hex ? 2.5 : 0)
                                        .padding(-5)
                                )
                                .onTapGesture { viewModel.colorHex = hex }
                                .accessibilityAddTraits(.isButton)
                        }
                    }
                    .padding(.vertical, 10)
                    .sensoryFeedback(.selection, trigger: viewModel.colorHex)
                }
                .formRow()

                Section("Notes") {
                    TextField("Favorite album, songs to hear live…", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(2...6)
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle(viewModel.artist == nil ? "New Artist" : "Edit Artist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let artist = viewModel.save(in: context)
                        onSave?(artist)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }
}
