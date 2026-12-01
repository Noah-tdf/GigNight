import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Gemini API key", text: $viewModel.geminiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Model", text: $viewModel.geminiModel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.mono(15))
                    testRow(state: viewModel.geminiTest) { await viewModel.testGemini() }
                    Link(destination: URL(string: "https://aistudio.google.com/apikey")!) {
                        Label("Get a free key in Google AI Studio", systemImage: "arrow.up.right.square")
                    }
                } header: {
                    Text("AI · Google Gemini")
                } footer: {
                    Text("Powers Smart Add: scanning tickets and posters, and creating shows from a sentence. Free tier only — no billing needed.")
                }
                .formRow()

                Section {
                    SecureField("Ticketmaster consumer key", text: $viewModel.ticketmasterKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Home city", text: $viewModel.homeCity)
                    testRow(state: viewModel.ticketmasterTest) { await viewModel.testTicketmaster() }
                    Link(destination: URL(string: "https://developer.ticketmaster.com/products-and-docs/apis/getting-started/")!) {
                        Label("Get a free Ticketmaster key", systemImage: "arrow.up.right.square")
                    }
                } header: {
                    Text("Discover · Ticketmaster")
                } footer: {
                    Text("Keys are stored in the iOS Keychain on this device and never leave it except to call the service.")
                }
                .formRow()

                Section {
                    LabeledContent("Artwork & previews", value: "iTunes Search")
                    LabeledContent("Weather", value: "Open-Meteo")
                    LabeledContent("Maps", value: "Apple MapKit")
                } header: {
                    Text("Built-in services · no key needed")
                }
                .formRow()

                Section("Data") {
                    Button("Reload Sample Lineup", systemImage: "arrow.clockwise") { viewModel.confirmingReload = true }
                    Button("Erase Everything", systemImage: "trash", role: .destructive) { viewModel.confirmingErase = true }
                }
                .formRow()

                Section {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    LabeledContent("Made by", value: "Ryan Liautaud & Noah Bouffard")
                } header: {
                    Text("About GigNight")
                }
                .formRow()
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ink)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .confirmationDialog("Replace your data with the sample lineup?", isPresented: $viewModel.confirmingReload, titleVisibility: .visible) {
                Button("Reload Sample Lineup", role: .destructive) { viewModel.reloadSampleData(in: context) }
            } message: {
                Text("All current shows, artists and venues will be deleted.")
            }
            .confirmationDialog("Erase all GigNight data?", isPresented: $viewModel.confirmingErase, titleVisibility: .visible) {
                Button("Erase Everything", role: .destructive) { viewModel.eraseEverything(in: context) }
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    private func testRow(state: SettingsViewModel.TestState, action: @escaping () async -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Task { await action() }
            } label: {
                HStack {
                    Label("Test Connection", systemImage: "bolt.horizontal.circle")
                    Spacer()
                    switch state {
                    case .idle: EmptyView()
                    case .testing: ProgressView()
                    case .success:
                        Label("Connected", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.sage)
                            .font(.system(size: 14, weight: .semibold))
                    case .failure:
                        Image(systemName: "xmark.octagon.fill").foregroundStyle(Theme.stage)
                    }
                }
            }
            if case .failure(let message) = state {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.stage)
            }
        }
    }
}
