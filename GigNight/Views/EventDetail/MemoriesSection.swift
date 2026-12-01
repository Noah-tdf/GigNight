import SwiftUI
import SwiftData
import PhotosUI

/// Rating, notes and a photo roll for a show you've been to.
struct MemoriesSection: View {
    @Environment(\.modelContext) private var context
    @Bindable var event: Event
    var onOpenImage: (UIImage) -> Void

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var isImporting = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Memories")

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(ratingCaption)
                        .font(.poster(24))
                        .foregroundStyle(Theme.text)
                        .contentTransition(.opacity)
                    RatingPicker(rating: $event.rating)
                }

                Divider().overlay(Theme.line)

                TextField("Setlist highlights, the opener, the moment you'll keep…", text: $event.notes, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.text)
                    .lineLimit(3...12)
            }
            .cardStyle(padding: 18)
            .animation(.snappy, value: event.rating)

            LazyVGrid(columns: columns, spacing: 6) {
                PhotosPicker(selection: $pickerItems, maxSelectionCount: 12, matching: .images) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            VStack(spacing: 6) {
                                if isImporting {
                                    ProgressView()
                                } else {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 20, weight: .semibold))
                                    Text("ADD")
                                        .font(.mono(10, weight: .bold))
                                        .tracking(1.5)
                                }
                            }
                            .foregroundStyle(Theme.textSecondary)
                        }
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.surface))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
                        )
                }
                .buttonStyle(.plain)

                ForEach(event.sortedPhotos) { photo in
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay { DataThumbnail(data: photo.data) }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onTapGesture {
                            if let image = UIImage(data: photo.data) { onOpenImage(image) }
                        }
                        .contextMenu {
                            Button("Delete Photo", systemImage: "trash", role: .destructive) {
                                withAnimation { context.delete(photo) }
                            }
                        }
                }
            }
        }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task { await importPhotos(items) }
        }
    }

    private var ratingCaption: String {
        switch event.rating {
        case 1: "Not my night"
        case 2: "It was alright"
        case 3: "Solid show"
        case 4: "Really great"
        case 5: "All-timer"
        default: "How was it?"
        }
    }

    private func importPhotos(_ items: [PhotosPickerItem]) async {
        isImporting = true
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let jpeg = ImageTools.compressedJPEG(from: data) else { continue }
            let photo = EventPhoto(data: jpeg)
            context.insert(photo)
            withAnimation { photo.event = event }
        }
        try? context.save()
        pickerItems = []
        isImporting = false
    }
}
