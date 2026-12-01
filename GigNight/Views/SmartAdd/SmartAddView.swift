import SwiftUI
import PhotosUI

/// AI quick add: scan a ticket/poster or describe a show, review the result, save.
struct SmartAddView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: SmartAddViewModel
    @State private var showingSettings = false
    @FocusState private var promptFocused: Bool

    init(mode: SmartAddViewModel.Mode) {
        _viewModel = State(initialValue: SmartAddViewModel(mode: mode))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    intro

                    Picker("Mode", selection: $viewModel.mode.animation(.snappy)) {
                        ForEach(SmartAddViewModel.Mode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode == .scan ? "doc.viewfinder" : "text.bubble").tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if !viewModel.hasKey {
                        keyBanner
                    }

                    switch viewModel.mode {
                    case .scan: scanPanel
                    case .describe: describePanel
                    }

                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.stage)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.stage.opacity(0.12)))
                    }

                    runButton
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.ink.ignoresSafeArea())
            .navigationTitle("Smart Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .navigationDestination(item: $viewModel.draft) { draft in
                DraftReviewScreen(draft: draft) { dismiss() }
            }
            .onChange(of: viewModel.pickerItem) { _, _ in
                Task { await viewModel.loadPickedImage() }
            }
            .fullScreenCover(isPresented: $viewModel.showingCamera) {
                CameraPicker { viewModel.useCameraImage($0) }
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 46, height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.amber, Theme.stage], startPoint: .topLeading, endPoint: .bottomTrailing))
                )
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.mode == .scan ? "SCAN A TICKET" : "JUST SAY IT")
                    .font(.poster(28))
                    .foregroundStyle(Theme.text)
                Text(viewModel.mode == .scan
                     ? "Snap a ticket, e-ticket screenshot or gig poster. Gemini reads the artist, venue, date, seat and price for you."
                     : "Type the show the way you'd text a friend. Gemini turns it into a full event.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private var keyBanner: some View {
        Button {
            showingSettings = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "key.fill")
                    .foregroundStyle(Theme.amber)
                Text("Add your free Gemini API key in Settings to use Smart Add.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.amber.opacity(0.12)))
        }
        .buttonStyle(.plain)
    }

    private var scanPanel: some View {
        VStack(spacing: 12) {
            if let data = viewModel.imageData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 340)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        if viewModel.isWorking { ScanningOverlay() }
                    }
                    .overlay(alignment: .topTrailing) {
                        Button {
                            withAnimation { viewModel.imageData = nil }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(CircleIconStyle())
                        .padding(10)
                        .disabled(viewModel.isWorking)
                    }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "doc.viewfinder")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(Theme.stage)
                    Text("No image yet")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text("Tickets, screenshots and posters all work.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                )
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $viewModel.pickerItem, matching: .images) {
                    Label("Photo Library", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryPillStyle())

                if CameraPicker.isAvailable {
                    Button {
                        viewModel.showingCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryPillStyle())
                }
            }
        }
    }

    private var describePanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("e.g. Arctic Monkeys at the Bell Centre next Friday, section 112 row F, paid $189 with Ryan",
                      text: $viewModel.prompt, axis: .vertical)
                .focused($promptFocused)
                .lineLimit(4...8)
                .font(.system(size: 16))
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
                .overlay {
                    if viewModel.isWorking {
                        RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.black.opacity(0.35))
                        ProgressView()
                    }
                }

            Text("TRY ONE")
                .font(.mono(10, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 4)
            ForEach(SmartAddViewModel.examplePrompts, id: \.self) { example in
                Button {
                    viewModel.prompt = example
                } label: {
                    Text(example)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var runButton: some View {
        Button {
            promptFocused = false
            Task { await viewModel.run() }
        } label: {
            HStack(spacing: 8) {
                if viewModel.isWorking {
                    ProgressView().tint(Theme.ink)
                    Text("Reading…")
                } else {
                    Image(systemName: "sparkles")
                    Text(viewModel.mode == .scan ? "Extract Show Details" : "Create Show")
                }
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Capsule().fill(viewModel.canRun || viewModel.isWorking ? Theme.stage : Theme.raised))
        }
        .disabled(!viewModel.canRun || !viewModel.hasKey)
        .sensoryFeedback(.success, trigger: viewModel.draft != nil)
    }
}

/// Holds the editor ViewModel for an AI draft so it survives view updates.
private struct DraftReviewScreen: View {
    @State private var viewModel: EventEditorViewModel
    let onSaved: () -> Void

    init(draft: EventDraft, onSaved: @escaping () -> Void) {
        _viewModel = State(initialValue: EventEditorViewModel(draft: draft))
        self.onSaved = onSaved
    }

    var body: some View {
        EventEditorForm(viewModel: viewModel) { _ in onSaved() }
            .navigationTitle("Review Show")
    }
}

/// A light sweeping across the image while Gemini reads it.
private struct ScanningOverlay: View {
    @State private var sweep = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Color.black.opacity(0.3)
                LinearGradient(colors: [.clear, Theme.stage.opacity(0.8), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 70)
                    .offset(y: sweep ? geo.size.height - 35 : -35)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { sweep = true }
        }
    }
}

struct SecondaryPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Theme.text)
            .padding(.vertical, 13)
            .background(Capsule().fill(Theme.surface))
            .overlay(Capsule().strokeBorder(Theme.line))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
