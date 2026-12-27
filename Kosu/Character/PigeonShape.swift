import SwiftUI

/// The outline of the pigeon and the places on it that the drawing and the items share.
/// Everything is measured from the top of the head, so it follows every pose.
struct PigeonShape {
    let top: Double
    let height: Double

    var bottom: Double { top + height }
    var eyes: Double { y(0.23) }
    var neck: Double { y(0.50) }
    var shoulders: Double { y(0.55) }

    /// A height on the body, from 0 at the top of the head to 1 at the feet.
    func y(_ share: Double) -> Double { top + height * share }

    var body: Path {
        var path = Path()
        path.move(to: point(100, 0))
        path.addCurve(to: point(134, 0.29), control1: point(124, 0), control2: point(134, 0.14))
        path.addCurve(to: point(152, 0.70), control1: point(136, 0.45), control2: point(152, 0.52))
        path.addCurve(to: point(100, 1), control1: point(152, 0.89), control2: point(130, 1))
        path.addCurve(to: point(48, 0.70), control1: point(70, 1), control2: point(48, 0.89))
        path.addCurve(to: point(66, 0.29), control1: point(48, 0.52), control2: point(64, 0.45))
        path.addCurve(to: point(100, 0), control1: point(66, 0.14), control2: point(76, 0))
        path.closeSubpath()
        return path
    }

    /// A stripe around the neck. Clip it to the body.
    func neckBand(from start: Double, to end: Double) -> Path {
        var path = Path()
        path.move(to: point(40, start))
        path.addQuadCurve(to: point(160, start), control: point(100, start + 0.17))
        path.addLine(to: point(160, end))
        path.addQuadCurve(to: point(40, end), control: point(100, end + 0.17))
        path.closeSubpath()
        return path
    }

    private func point(_ x: Double, _ share: Double) -> CGPoint { CGPoint(x: x, y: y(share)) }
}
