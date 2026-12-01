import SwiftUI

/// A rounded card with two semicircle notches punched out where a ticket tears.
/// `.vertical` puts the notches on the top and bottom edges (the tear line runs top to bottom);
/// `.horizontal` puts them on the left and right edges. A negative offset is measured from the far edge.
struct TicketShape: Shape {
    var axis: Axis = .vertical
    var notchOffset: CGFloat
    var notchRadius: CGFloat = 9
    var cornerRadius: CGFloat = 16

    func path(in rect: CGRect) -> Path {
        let r = cornerRadius
        let n = notchRadius
        var p = Path()

        switch axis {
        case .vertical:
            let x = rect.minX + (notchOffset >= 0 ? notchOffset : rect.width + notchOffset)
            p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
            p.addLine(to: CGPoint(x: x - n, y: rect.minY))
            p.addArc(center: CGPoint(x: x, y: rect.minY), radius: n,
                     startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
            p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
            p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY + r), radius: r)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
            p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.maxX - r, y: rect.maxY), radius: r)
            p.addLine(to: CGPoint(x: x + n, y: rect.maxY))
            p.addArc(center: CGPoint(x: x, y: rect.maxY), radius: n,
                     startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
            p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
            p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY - r), radius: r)
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
            p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.minX + r, y: rect.minY), radius: r)

        case .horizontal:
            let y = rect.minY + (notchOffset >= 0 ? notchOffset : rect.height + notchOffset)
            p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
            p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY + r), radius: r)
            p.addLine(to: CGPoint(x: rect.maxX, y: y - n))
            p.addArc(center: CGPoint(x: rect.maxX, y: y), radius: n,
                     startAngle: .degrees(270), endAngle: .degrees(90), clockwise: true)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
            p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.maxX - r, y: rect.maxY), radius: r)
            p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
            p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY - r), radius: r)
            p.addLine(to: CGPoint(x: rect.minX, y: y + n))
            p.addArc(center: CGPoint(x: rect.minX, y: y), radius: n,
                     startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
            p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.minX + r, y: rect.minY), radius: r)
        }

        p.closeSubpath()
        return p
    }
}

/// The dashed tear line between notches.
struct Perforation: Shape {
    var axis: Axis

    func path(in rect: CGRect) -> Path {
        var p = Path()
        if axis == .vertical {
            p.move(to: CGPoint(x: rect.midX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        } else {
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
        return p
    }
}

struct Barcode: View {
    let seed: Int
    var color: Color = Theme.paperInk

    var body: some View {
        Canvas { ctx, size in
            var rng = SeededRandom(seed: seed)
            let widths: [CGFloat] = [1, 1, 2, 2, 3, 4]
            var x: CGFloat = 0
            while x < size.width {
                let w = widths.randomElement(using: &rng) ?? 1
                ctx.fill(Path(CGRect(x: x, y: 0, width: min(w, size.width - x), height: size.height)), with: .color(color))
                x += w + CGFloat(Int.random(in: 1...3, using: &rng))
            }
        }
    }
}

struct DownTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
