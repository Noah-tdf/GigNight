import Foundation
import SwiftData
import Observation

/// API keys, home city and data management.
@Observable
final class SettingsViewModel {
    enum TestState: Equatable {
        case idle
        case testing
        case success
        case failure(String)
    }

    var geminiKey = AppSettings.geminiKey ?? ""
    var geminiModel = AppSettings.geminiModel
    var ticketmasterKey = AppSettings.ticketmasterKey ?? ""
    var homeCity = AppSettings.homeCity
    var geminiTest: TestState = .idle
    var ticketmasterTest: TestState = .idle
    var confirmingReload = false
    var confirmingErase = false

    func save() {
        AppSettings.geminiKey = geminiKey
        AppSettings.geminiModel = geminiModel.trimmed.isEmpty ? AppSettings.defaultGeminiModel : geminiModel
        AppSettings.ticketmasterKey = ticketmasterKey
        AppSettings.homeCity = homeCity
    }

    @MainActor
    func testGemini() async {
        save()
        geminiTest = .testing
        do {
            try await AppSettings.gemini().ping()
            geminiTest = .success
        } catch {
            geminiTest = .failure(error.localizedDescription)
        }
    }

    @MainActor
    func testTicketmaster() async {
        save()
        ticketmasterTest = .testing
        do {
            _ = try await AppSettings.ticketmaster().searchConcerts(city: homeCity, keyword: "", page: 0)
            ticketmasterTest = .success
        } catch {
            ticketmasterTest = .failure(error.localizedDescription)
        }
    }

    @MainActor
    func reloadSampleData(in context: ModelContext) {
        LibraryRepository(context: context).reloadSampleData()
        Task { await ArtworkService.shared.syncMissing(in: context) }
    }

    @MainActor
    func eraseEverything(in context: ModelContext) {
        LibraryRepository(context: context).eraseEverything()
    }
}
