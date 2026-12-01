import Foundation
import SwiftData

@Model
final class EventPhoto {
    var id: UUID = UUID()
    @Attribute(.externalStorage) var data: Data = Data()
    var createdAt: Date = Date.now
    var event: Event?

    init(data: Data) {
        self.data = data
    }
}
