import SwiftUI
import PhotosUI
import Observation

/// AI-powered quick add: a ticket/poster photo or a sentence → Gemini → a prefilled show to review.
@Observable
final class SmartAddViewModel {
    enum Mode: String, CaseIterable, Identifiable {
        case scan = "Scan"
        case describe = "Describe"
        var id: Self { self }
    }

    var mode: Mode
    var imageData: Data?
    var pickerItem: PhotosPickerItem?
    var prompt = ""
    var showingCamera = false
    private(set) var isWorking = false
    var errorMessage: String?
    /// Setting this pushes the editor.
    var draft: EventDraft?

    init(mode: Mode) {
        self.mode = mode
    }

    var hasKey: Bool { AppSettings.geminiKey != nil }

    var canRun: Bool {
        guard !isWorking else { return false }
        return mode == .scan ? imageData != nil : prompt.trimmed.count > 5
    }

    static let examplePrompts = [
        "Fontaines D.C. at MTELUS on March 14, floor tickets $72 with Ryan and Maya",
        "Osheaga next summer, Kaytranada headlining Saturday",
        "SZA at Scotiabank Arena Feb 28, section 204 row K seat 3, paid $145",
    ]

    @MainActor
    func loadPickedImage() async {
        guard let pickerItem else { return }
        defer { self.pickerItem = nil }
        if let data = try? await pickerItem.loadTransferable(type: Data.self) {
            imageData = ImageTools.compressedJPEG(from: data, maxDimension: 2000)
        }
    }

    @MainActor
    func useCameraImage(_ image: UIImage) {
        imageData = image.jpegData(compressionQuality: 0.85)
    }

    @MainActor
    func run() async {
        errorMessage = nil
        isWorking = true
        defer { isWorking = false }
        do {
            let service = try AppSettings.gemini()
            var result = try await service.extractEvent(
                image: mode == .scan ? imageData : nil,
                text: mode == .describe ? prompt : nil
            )
            if mode == .scan { result.ticketImage = imageData }
            draft = result
        } catch is CancellationError {
            return
        } catch APIError.emptyResult {
            errorMessage = mode == .scan
                ? "Couldn't find a show in that image. Try a clearer photo of the ticket or poster."
                : "Couldn't find a show in that text. Mention at least the artist or the venue."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
