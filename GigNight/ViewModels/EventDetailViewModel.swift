import SwiftUI
import SwiftData
import PhotosUI
import Observation

/// Actions and async work for the event detail screen: photos, reminders, weather, sharing, deletion.
@Observable
final class EventDetailViewModel {
    var showingEditor = false
    var showingCalendar = false
    var showingShare = false
    var confirmingDelete = false
    var ticketPickerItem: PhotosPickerItem?
    var memoryPickerItems: [PhotosPickerItem] = []
    var isImportingPhotos = false
    var viewer: ViewerImage?
    var forecast: DayForecast?

    @MainActor
    func attachTicket(to event: Event) async {
        guard let item = ticketPickerItem else { return }
        defer { ticketPickerItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        event.ticketImage = ImageTools.compressedJPEG(from: data)
    }

    @MainActor
    func importMemories(into event: Event, context: ModelContext) async {
        let items = memoryPickerItems
        guard !items.isEmpty else { return }
        isImportingPhotos = true
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let jpeg = ImageTools.compressedJPEG(from: data) else { continue }
            let photo = EventPhoto(data: jpeg)
            context.insert(photo)
            photo.event = event
        }
        try? context.save()
        memoryPickerItems = []
        isImportingPhotos = false
    }

    @MainActor
    func deletePhoto(_ photo: EventPhoto, context: ModelContext) {
        context.delete(photo)
        try? context.save()
    }

    @MainActor
    func openPhoto(_ data: Data) {
        if let image = UIImage(data: data) { viewer = ViewerImage(image: image) }
    }

    @MainActor
    func syncReminder(for event: Event) {
        Task { await ReminderService.sync(event) }
    }

    /// Show-day forecast from Open-Meteo, only when the show is within forecast range.
    @MainActor
    func loadForecast(for event: Event) async {
        guard WeatherService.forecastRange.contains(event.daysAway),
              let coordinate = event.venue?.coordinate else {
            forecast = nil
            return
        }
        forecast = try? await WeatherService().forecast(
            latitude: coordinate.latitude, longitude: coordinate.longitude, on: event.date)
    }

    /// Dismisses first, then deletes, so the screen never reads a deleted model.
    @MainActor
    func delete(_ event: Event, context: ModelContext, dismiss: DismissAction) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            EventActions.delete(event, in: context)
        }
    }
}
