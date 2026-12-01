import SwiftUI

/// Generative gig-poster artwork: a duotone field, a "stage light" sun, speaker rings and print grain.
/// The same seed always draws the same poster, so each event keeps its look.
struct PosterArt: View {
    let color: Color
    let seed: Int
    var grain = true

    var body: some View {
        Canvas { ctx, size in
            guard size.width > 1, size.height > 1 else { return }
            var rng = SeededRandom(seed: seed)
            let rect = CGRect(origin: .zero, size: size)
            let side = max(size.width, size.height)

            let deep = color.adjusted(brightness: 0.34, saturation: 1.1)
            ctx.fill(Path(rect), with: .linearGradient(
                Gradient(colors: [color.adjusted(brightness: 0.85), deep]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width * 0.5, y: size.height)
            ))

            let sunRadius = side * Double.random(in: 0.26...0.4, using: &rng)
            let sunCenter = CGPoint(
                x: size.width * Double.random(in: 0.55...0.92, using: &rng),
                y: size.height * Double.random(in: 0.1...0.38, using: &rng)
            )
            let sun = Path(ellipseIn: CGRect(x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius,
                                             width: sunRadius * 2, height: sunRadius * 2))
            ctx.fill(sun, with: .linearGradient(
                Gradient(colors: [color.hueShifted(0.04).adjusted(brightness: 1.2), color]),
                startPoint: CGPoint(x: sunCenter.x, y: sunCenter.y - sunRadius),
                endPoint: CGPoint(x: sunCenter.x, y: sunCenter.y + sunRadius)
            ))

            let ringCenter = CGPoint(
                x: size.width * Double.random(in: 0...0.35, using: &rng),
                y: size.height * Double.random(in: 0.65...1.0, using: &rng)
            )
            for i in 1...24 {
                let r = side * 0.055 * Double(i)
                let ring = Path(ellipseIn: CGRect(x: ringCenter.x - r, y: ringCenter.y - r, width: r * 2, height: r * 2))
                ctx.stroke(ring, with: .color(.black.opacity(0.16)), lineWidth: 1.4)
            }

            if grain {
                let count = Int(size.width * size.height / 60)
                for _ in 0..<count {
                    let x = Double.random(in: 0..<size.width, using: &rng)
                    let y = Double.random(in: 0..<size.height, using: &rng)
                    let light = Bool.random(using: &rng)
                    ctx.fill(Path(CGRect(x: x, y: y, width: 1, height: 1)),
                             with: .color(light ? .white.opacity(0.08) : .black.opacity(0.12)))
                }
            }
        }
    }
}

/// Stretchy poster header used at the top of detail screens.
struct PosterHeader<Content: View>: View {
    let color: Color
    let seed: Int
    var imageData: Data? = nil
    var height: CGFloat = 440
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { geo in
            let pull = max(0, geo.frame(in: .scrollView).minY)
            ZStack(alignment: .bottomLeading) {
                ArtworkBackdrop(data: imageData, color: color, seed: seed)
                    .frame(width: geo.size.width, height: height)
                    .scaleEffect(1 + pull / height, anchor: .bottom)

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.3),
                        .init(color: Theme.ink.opacity(0.75), location: 0.78),
                        .init(color: Theme.ink, location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                content
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }
            .frame(width: geo.size.width, height: height)
        }
        .frame(height: height)
    }
}

#Preview {
    PosterArt(color: Theme.stage, seed: 42)
        .frame(width: 360, height: 460)
}
