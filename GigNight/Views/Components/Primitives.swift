import SwiftUI
import UIKit

struct StatusPill: View {
    let status: EventStatus
    var onPaper = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status.color)
                .frame(width: 6, height: 6)
            Text(status.short.uppercased())
                .font(.mono(10, weight: .bold))
                .tracking(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .foregroundStyle(onPaper ? Theme.paper : Theme.text)
        .background(Capsule().fill(onPaper ? Theme.paperInk : Color.white.opacity(0.08)))
    }
}

struct SectionLabel: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title.uppercased())
            .font(.mono(11, weight: .semibold))
            .tracking(1.8)
            .foregroundStyle(Theme.textTertiary)
    }
}

struct StatBlock: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value)
                .font(.poster(34))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label.uppercased())
                .font(.mono(9, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(Theme.textTertiary)
        }
        .cardStyle(padding: 14)
    }
}

/// A settings-style row with a tinted icon tile.
struct InfoRow: View {
    let icon: String
    let tint: Color
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var showsChevron = true

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tint.opacity(0.16)))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.text)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if let value {
                Text(value)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct RatingPicker: View {
    @Binding var rating: Int
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { value in
                Button {
                    withAnimation(.snappy) { rating = rating == value ? 0 : value }
                } label: {
                    Image(systemName: value <= rating ? "star.fill" : "star")
                        .font(.system(size: size, weight: .semibold))
                        .foregroundStyle(value <= rating ? Theme.amber : Theme.textTertiary)
                        .scaleEffect(value <= rating ? 1 : 0.88)
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: rating)
    }
}

struct RatingStars: View {
    let rating: Int
    var size: CGFloat = 10
    var color: Color = Theme.paperInk

    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(1...5, id: \.self) { value in
                Image(systemName: value <= rating ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .opacity(value <= rating ? 1 : 0.3)
            }
        }
        .foregroundStyle(color)
    }
}

/// Wraps chips onto as many lines as needed.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Decodes stored image data off the main render pass as a downsized thumbnail.
struct DataThumbnail: View {
    let data: Data
    var maxPixel: CGFloat = 600
    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    Theme.raised
                }
            }
            .clipped()
            .task(id: data.count) {
                guard let full = UIImage(data: data) else { return }
                let scale = min(1, maxPixel / max(full.size.width, full.size.height, 1))
                let target = CGSize(width: full.size.width * scale, height: full.size.height * scale)
                let thumb = await full.byPreparingThumbnail(ofSize: target) ?? full
                withAnimation(.easeOut(duration: 0.2)) { image = thumb }
            }
    }
}

struct ViewerImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct PhotoViewer: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 12) {
                ShareLink(item: Image(uiImage: image), preview: SharePreview("GigNight photo", image: Image(uiImage: image))) {
                    Image(systemName: "square.and.arrow.up")
                }
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                }
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .buttonStyle(CircleIconStyle())
            .padding(20)
        }
    }
}

struct CircleIconStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 42, height: 42)
            .background(.ultraThinMaterial, in: Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}
