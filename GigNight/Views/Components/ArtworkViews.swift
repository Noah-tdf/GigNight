import SwiftUI
import UIKit

/// Shows the artist's real album artwork when it has been downloaded, otherwise the generative poster.
/// Decoding happens once per image, not on every render.
struct ArtworkBackdrop: View {
    let data: Data?
    let color: Color
    let seed: Int
    var tint: Double = 0.18

    @State private var image: UIImage?

    var body: some View {
        // Color.clear takes the proposed size; overlays fill it without growing the layout.
        Color.clear
            .overlay { PosterArt(color: color, seed: seed) }
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .overlay(color.opacity(tint).blendMode(.multiply))
                        .transition(.opacity)
                }
            }
            .clipped()
        .task(id: data?.count) {
            guard let data else {
                image = nil
                return
            }
            let decoded = UIImage(data: data)
            let prepared = await decoded?.byPreparingForDisplay()
            withAnimation(.easeOut(duration: 0.35)) { image = prepared ?? decoded }
        }
    }
}

extension Event {
    var artworkData: Data? { artist?.artworkData }
}

/// Days / hours / minutes / seconds until the show, ticking live.
struct LiveCountdown: View {
    let date: Date
    var compact = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let parts = components(from: context.date)
            HStack(spacing: compact ? 6 : 10) {
                unit(parts.days, "D")
                unit(parts.hours, "H")
                unit(parts.minutes, "M")
                if !compact { unit(parts.seconds, "S") }
            }
        }
    }

    private func unit(_ value: Int, _ label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text(String(format: "%02d", value))
                .font(.mono(compact ? 12 : 15, weight: .bold))
                .contentTransition(.numericText(countsDown: true))
            Text(label)
                .font(.mono(compact ? 9 : 10, weight: .bold))
                .opacity(0.6)
        }
    }

    private func components(from now: Date) -> (days: Int, hours: Int, minutes: Int, seconds: Int) {
        let total = max(0, Int(date.timeIntervalSince(now)))
        return (total / 86_400, (total % 86_400) / 3600, (total % 3600) / 60, total % 60)
    }
}

/// Little animated bars shown next to the song that's playing.
struct EqualizerBars: View {
    var color: Color = Theme.stage
    var isAnimating = true

    var body: some View {
        TimelineView(.animation(paused: !isAnimating)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<4, id: \.self) { index in
                    let phase = t * (4 + Double(index)) + Double(index) * 1.3
                    Capsule()
                        .fill(color)
                        .frame(width: 3, height: isAnimating ? 5 + 9 * abs(sin(phase)) : 4)
                }
            }
            .frame(height: 14, alignment: .bottom)
        }
    }
}

/// Camera capture for scanning tickets on a real device.
struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker

        init(parent: CameraPicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onCapture(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
