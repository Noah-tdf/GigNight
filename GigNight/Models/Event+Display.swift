import SwiftUI

extension Event {
    var color: Color { Color(hex: artist?.colorHex ?? "FF4F2B") }
    var seed: Int { id.stableSeed }
}

extension Artist {
    var color: Color { Color(hex: colorHex) }
}
