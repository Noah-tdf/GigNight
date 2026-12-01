import SwiftUI

enum Theme {
    static let ink = Color(hex: "0B0B0D")
    static let surface = Color(hex: "151518")
    static let raised = Color(hex: "1F1F24")
    static let line = Color.white.opacity(0.09)

    /// Ticket stock: warm, slightly yellowed card.
    static let paper = Color(hex: "F2ECDF")
    static let paperInk = Color(hex: "1A1712")

    static let stage = Color(hex: "FF4F2B")
    static let amber = Color(hex: "F5C451")
    static let sage = Color(hex: "8BC79A")
    static let sky = Color(hex: "6C8CFF")

    static let text = Color(hex: "F4F1EA")
    static let textSecondary = Color(hex: "F4F1EA").opacity(0.62)
    static let textTertiary = Color(hex: "F4F1EA").opacity(0.38)
}

enum ArtistPalette {
    static let colors = [
        "FF4F2B", "FF8A3D", "F5C451", "B9E05A", "8BC79A", "5FC2C9",
        "3FA7FF", "6C8CFF", "A98BFF", "E86AA6", "FF6B6B", "D9C7A7",
    ]

    static var random: String { colors.randomElement() ?? "FF4F2B" }
}

extension Font {
    /// Condensed, heavy display type — reads like a gig poster.
    static func poster(_ size: CGFloat, weight: Font.Weight = .black) -> Font {
        .system(size: size, weight: weight).width(.compressed)
    }

    /// Monospaced type for ticket fields and labels.
    static func mono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: 1
        )
    }

    func adjusted(brightness factor: CGFloat, saturation saturationFactor: CGFloat = 1) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: h, saturation: min(s * saturationFactor, 1), brightness: min(b * factor, 1), opacity: a)
    }

    func hueShifted(_ amount: CGFloat) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        var shifted = h + amount
        if shifted > 1 { shifted -= 1 }
        if shifted < 0 { shifted += 1 }
        return Color(hue: shifted, saturation: s, brightness: b, opacity: a)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    func formRow() -> some View {
        listRowBackground(Theme.surface)
    }

    /// Fades scrolling content out under the status bar on screens without a nav bar.
    func statusBarFade() -> some View {
        overlay(alignment: .top) {
            LinearGradient(colors: [Theme.ink, Theme.ink.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
        }
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.22), value: configuration.isPressed)
    }
}
