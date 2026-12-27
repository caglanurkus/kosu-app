import KosuCore
import SwiftUI

/// Draws the items over the character's body, in the same 200 × 200 space.
/// Everything hangs on the body's top and height, so it follows every pose.
struct ItemArt {
    let pose: CharacterPose
    let top: Double

    private static let red = Color(red: 0.90, green: 0.26, blue: 0.29)
    private static let darkRed = Color(red: 0.70, green: 0.15, blue: 0.20)
    private static let gold = Color(red: 1.00, green: 0.79, blue: 0.22)
    private static let darkGold = Color(red: 0.86, green: 0.58, blue: 0.09)
    private static let ink = Color(red: 0.13, green: 0.16, blue: 0.22)

    private var bottom: Double { top + pose.bodyHeight }
    private var neck: Double { top + pose.bodyHeight * 0.61 }
    private var middle: Double { 100 + pose.faceShift }
    private var bodyShape: Path {
        Path(roundedRect: CGRect(x: 50, y: top, width: 100, height: pose.bodyHeight), cornerRadius: 48, style: .continuous)
    }

    // MARK: Behind the body

    func drawBack(_ badge: Badge?, in context: GraphicsContext) {
        switch badge {
        case .total100k: cape(in: context, color: Self.red, edge: Self.darkRed)
        case .total1000k: cape(in: context, color: Self.gold, edge: Self.darkGold)
        case .steps20k: rockets(in: context)
        default: break
        }
    }

    private func cape(in context: GraphicsContext, color: Color, edge: Color) {
        // Blows backwards when the character moves.
        let sway = -pose.faceShift * 1.6
        let flutter = pose.lift * 0.6
        var path = Path()
        path.move(to: CGPoint(x: 62, y: top + 34))
        path.addQuadCurve(to: CGPoint(x: 24 + sway, y: bottom + 6 - flutter), control: CGPoint(x: 38 + sway / 2, y: top + 62))
        path.addQuadCurve(to: CGPoint(x: 100 + sway, y: bottom + 4), control: CGPoint(x: 62 + sway, y: bottom + 16))
        path.addQuadCurve(to: CGPoint(x: 176 + sway, y: bottom + 6 - flutter), control: CGPoint(x: 138 + sway, y: bottom + 16))
        path.addQuadCurve(to: CGPoint(x: 138, y: top + 34), control: CGPoint(x: 162 + sway / 2, y: top + 62))
        path.closeSubpath()
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(edge), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
    }

    private func rockets(in context: GraphicsContext) {
        let shell = Color(red: 0.80, green: 0.84, blue: 0.90)
        let isFlying = pose.lift > 0
        for x in [43.0, 157.0] {
            let tube = CGRect(x: x - 12, y: top + 30, width: 24, height: pose.bodyHeight - 46)
            if isFlying {
                for (width, length, color) in [(18.0, 16 + pose.lift * 1.4, Color.orange), (9, 9 + pose.lift * 0.8, Color.yellow)] {
                    var flame = Path()
                    flame.move(to: CGPoint(x: x - width / 2, y: tube.maxY + 4))
                    flame.addQuadCurve(to: CGPoint(x: x, y: tube.maxY + 4 + length), control: CGPoint(x: x - width / 2, y: tube.maxY + 4 + length * 0.6))
                    flame.addQuadCurve(to: CGPoint(x: x + width / 2, y: tube.maxY + 4), control: CGPoint(x: x + width / 2, y: tube.maxY + 4 + length * 0.6))
                    context.fill(flame, with: .color(color))
                }
            }
            context.fill(Path(roundedRect: CGRect(x: x - 8, y: tube.maxY - 4, width: 16, height: 10), cornerRadius: 3), with: .color(Self.ink))
            context.fill(Path(roundedRect: tube, cornerRadius: 10), with: .color(shell))
            context.fill(Path(CGRect(x: tube.minX, y: tube.midY - 4, width: 24, height: 7)), with: .color(Self.red))
            var nose = Path()
            nose.move(to: CGPoint(x: tube.minX, y: tube.minY + 8))
            nose.addQuadCurve(to: CGPoint(x: x, y: tube.minY - 16), control: CGPoint(x: tube.minX + 1, y: tube.minY - 6))
            nose.addQuadCurve(to: CGPoint(x: tube.maxX, y: tube.minY + 8), control: CGPoint(x: tube.maxX - 1, y: tube.minY - 6))
            nose.closeSubpath()
            context.fill(nose, with: .color(Self.red))
        }
    }

    // MARK: On the body

    func drawNeck(_ badge: Badge?, back: Badge?, in context: GraphicsContext) {
        switch badge {
        case .firstRun: scarf(in: context)
        case .run10k: medal(in: context)
        default:
            // A cape needs something to hang on.
            if back == .total100k || back == .total1000k { capeCollar(in: context, color: back == .total100k ? Self.red : Self.gold) }
        }
    }

    private func scarf(in context: GraphicsContext) {
        let sway = -pose.faceShift
        var tail = Path()
        tail.move(to: CGPoint(x: 122, y: neck + 6))
        tail.addQuadCurve(to: CGPoint(x: 126 + sway, y: neck + 36), control: CGPoint(x: 132 + sway / 2, y: neck + 20))
        context.stroke(tail, with: .color(Self.darkRed), style: StrokeStyle(lineWidth: 15, lineCap: .butt))
        context.stroke(tail, with: .color(.white), style: StrokeStyle(lineWidth: 15, lineCap: .butt, dash: [4, 26], dashPhase: -22))

        let band = CGRect(x: 47, y: neck - 7, width: 106, height: 16)
        context.fill(Path(roundedRect: band, cornerRadius: 8), with: .color(Self.red))
        for x in [66.0, 90, 138] {
            context.fill(Path(CGRect(x: x, y: band.minY, width: 5, height: band.height)), with: .color(.white.opacity(0.9)))
        }
        context.fill(Path(roundedRect: CGRect(x: 111, y: neck - 9, width: 20, height: 20), cornerRadius: 7), with: .color(Self.darkRed))
    }

    private func medal(in context: GraphicsContext) {
        let center = CGPoint(x: 100 + pose.faceShift / 2, y: neck + 25)
        var clipped = context
        clipped.clip(to: bodyShape)
        for (x, color) in [(62.0, Self.red), (138.0, Color(red: 0.25, green: 0.45, blue: 0.90))] {
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: x, y: neck - 10))
            ribbon.addLine(to: CGPoint(x: center.x, y: center.y - 6))
            clipped.stroke(ribbon, with: .color(color), style: StrokeStyle(lineWidth: 8))
        }
        context.fill(circle(center, 14), with: .color(Self.darkGold))
        context.fill(circle(center, 11), with: .color(Self.gold))
        context.fill(star(center, 7), with: .color(.white))
    }

    private func capeCollar(in context: GraphicsContext, color: Color) {
        var cord = Path()
        cord.move(to: CGPoint(x: 52, y: neck - 8))
        cord.addQuadCurve(to: CGPoint(x: 148, y: neck - 8), control: CGPoint(x: 100, y: neck + 14))
        context.stroke(cord, with: .color(color), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        context.fill(circle(CGPoint(x: 100, y: neck + 3), 6), with: .color(color == Self.gold ? Self.red : Self.gold))
    }

    // MARK: On the face

    func drawEyes(_ badge: Badge?, in context: GraphicsContext) {
        guard badge == .streak7 else { return }
        let y = top + pose.bodyHeight * 0.36
        var frame = Path()
        frame.move(to: CGPoint(x: middle - 30, y: y - 5))
        frame.addLine(to: CGPoint(x: middle + 30, y: y - 5))
        context.stroke(frame, with: .color(Self.ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        for side in [-1.0, 1.0] {
            let lens = CGRect(x: middle + side * 18 - 14, y: y - 9, width: 28, height: 20)
            let corners = RectangleCornerRadii(topLeading: 5, bottomLeading: 11, bottomTrailing: 11, topTrailing: 5)
            context.fill(Path(roundedRect: lens, cornerRadii: corners), with: .color(Self.ink))
            var glint = Path()
            glint.move(to: CGPoint(x: lens.minX + 7, y: lens.minY + 11))
            glint.addLine(to: CGPoint(x: lens.minX + 13, y: lens.minY + 5))
            context.stroke(glint, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }

    // MARK: On the head

    /// True for items that would have leaves poking through.
    static func hidesLeaves(_ badge: Badge?) -> Bool { badge == .earlyBird || badge == .streak30 }

    func drawHead(_ badge: Badge?, in context: GraphicsContext) {
        switch badge {
        case .run5k: bandana(in: context)
        case .marathon: laurel(in: context)
        case .streak30: crown(in: context)
        case .earlyBird: roosterHat(in: context)
        default: break
        }
    }

    private func bandana(in context: GraphicsContext) {
        let y = top + 19
        for angle in [18.0, 48] {
            var knot = context
            knot.translateBy(x: 58, y: y + 1)
            knot.rotate(by: .degrees(angle - pose.lift))
            knot.fill(Path(ellipseIn: CGRect(x: -25, y: -4, width: 26, height: 9)), with: .color(Self.darkRed))
        }
        var clipped = context
        clipped.clip(to: bodyShape)
        clipped.fill(Path(CGRect(x: 40, y: y - 6, width: 120, height: 12)), with: .color(Self.red))
        for x in stride(from: 52.0, through: 150, by: 14) {
            clipped.fill(circle(CGPoint(x: x + pose.faceShift, y: y), 2.2), with: .color(.white))
        }
    }

    private func laurel(in context: GraphicsContext) {
        for side in [-1.0, 1.0] {
            for step in 0..<5 {
                // Along the curve of the head, from the temple up to the forehead.
                let angle = (72 - Double(step) * 14) * .pi / 180
                var leaf = context
                leaf.translateBy(x: 100 + side * 50 * sin(angle), y: top + 48 - 47 * cos(angle))
                leaf.rotate(by: .degrees(side * (angle * 180 / .pi - 50)))
                leaf.fill(Path(ellipseIn: CGRect(x: -5, y: -11, width: 10, height: 20)), with: .color(step % 2 == 0 ? Self.gold : Self.darkGold))
            }
        }
    }

    private func crown(in context: GraphicsContext) {
        let base = top + 12
        var path = Path()
        path.move(to: CGPoint(x: 68, y: base))
        for (x, y) in [(63.0, -25.0), (81, -11), (100, -32), (119, -11), (137, -25), (132, 0)] {
            path.addLine(to: CGPoint(x: x, y: base + y))
        }
        path.addQuadCurve(to: CGPoint(x: 68, y: base), control: CGPoint(x: 100, y: base + 8))
        context.fill(path, with: .color(Self.gold))
        context.stroke(path, with: .color(Self.darkGold), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        for (x, y) in [(63.0, -26.0), (100, -33), (137, -26)] {
            context.fill(circle(CGPoint(x: x, y: base + y), 4), with: .color(Self.red))
        }
        context.fill(circle(CGPoint(x: 100, y: base - 7), 5), with: .color(Color(red: 0.25, green: 0.45, blue: 0.90)))
    }

    private func roosterHat(in context: GraphicsContext) {
        for (x, y, radius) in [(80.0, 0.0, 10.0), (97, -7, 13), (115, -1, 10)] {
            context.fill(circle(CGPoint(x: x, y: top + y), radius), with: .color(Self.red))
        }
        var clipped = context
        clipped.clip(to: bodyShape)
        clipped.fill(Path(ellipseIn: CGRect(x: 36, y: top - 24, width: 128, height: 48)), with: .color(Color(red: 1, green: 0.97, blue: 0.90)))
        for side in [-1.0, 1.0] {
            context.fill(circle(CGPoint(x: middle + side * 13, y: top + 11), 2.8), with: .color(Self.ink))
        }
        var beak = Path()
        beak.move(to: CGPoint(x: middle - 8, y: top + 14))
        beak.addLine(to: CGPoint(x: middle + 8, y: top + 14))
        beak.addLine(to: CGPoint(x: middle, y: top + 26))
        beak.closeSubpath()
        context.fill(beak, with: .color(.orange))
    }

    // MARK: Shapes

    private func circle(_ center: CGPoint, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private func star(_ center: CGPoint, _ radius: Double) -> Path {
        var path = Path()
        path.addLines((0..<10).map { index in
            let angle = Double(index) * .pi / 5
            let length = index % 2 == 0 ? radius : radius * 0.45
            return CGPoint(x: center.x + length * sin(angle), y: center.y - length * cos(angle))
        })
        path.closeSubpath()
        return path
    }
}
