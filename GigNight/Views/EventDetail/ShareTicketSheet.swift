import SwiftUI

/// Renders the show as a story-sized ticket image the user can share anywhere.
struct ShareTicketSheet: View {
    let event: Event
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var rendered: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer(minLength: 0)
                ShareableTicket(event: event)
                    .frame(width: 300, height: 533)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
                Spacer(minLength: 0)

                if let rendered {
                    let image = Image(uiImage: rendered)
                    ShareLink(item: image, preview: SharePreview(event.displayName, image: image)) {
                        Label("Share ticket", systemImage: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Capsule().fill(Theme.stage))
                    }
                    .padding(.horizontal, 24)
                } else {
                    ProgressView().frame(height: 50)
                }
            }
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.ink)
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { render() }
        }
    }

    @MainActor
    private func render() {
        let renderer = ImageRenderer(content: ShareableTicket(event: event, decodedArtwork: true).frame(width: 360, height: 640))
        renderer.scale = max(displayScale, 3)
        rendered = renderer.uiImage
    }
}

/// The 9:16 card: artwork poster on top, the ticket stub underneath.
struct ShareableTicket: View {
    let event: Event
    /// ImageRenderer can't wait for async decoding, so the export decodes synchronously.
    var decodedArtwork = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                if decodedArtwork, let data = event.artworkData, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .overlay(event.color.opacity(0.18).blendMode(.multiply))
                } else if decodedArtwork {
                    PosterArt(color: event.color, seed: event.seed)
                } else {
                    ArtworkBackdrop(data: event.artworkData, color: event.color, seed: event.seed)
                }
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.status == .attended ? "I WAS THERE" : "SEE YOU THERE")
                        .font(.mono(10, weight: .bold))
                        .tracking(2)
                        .opacity(0.8)
                    Text(event.displayName.uppercased())
                        .font(.poster(54))
                        .lineLimit(2)
                        .minimumScaleFactor(0.4)
                }
                .foregroundStyle(Theme.paper)
                .padding(20)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 380)
            .clipped()

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    field("Date", event.date.gnShort)
                    field("Doors", event.date.gnTime)
                }
                field("Venue", event.venueLine)
                HStack {
                    if event.status == .attended, event.rating > 0 {
                        RatingStars(rating: event.rating, size: 13)
                    } else {
                        Text(event.ticketNumber).font(.mono(12, weight: .bold))
                    }
                    Spacer()
                    Text("GIG").font(.poster(20)) + Text("NIGHT").font(.poster(20)).foregroundColor(Theme.stage)
                }
                Barcode(seed: event.seed).frame(height: 30)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .foregroundStyle(Theme.paperInk)
            .background(Theme.paper)
        }
        .background(Theme.paper)
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased()).font(.mono(9, weight: .semibold)).tracking(1.4).opacity(0.5)
            Text(value).font(.mono(14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
