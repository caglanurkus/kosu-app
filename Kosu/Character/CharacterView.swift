import KosuCore
import SwiftUI

/// Colors of the pigeon, which change at levels 5 and 10.
struct CharacterPalette {
    let body, belly, wing, stripe, legs: Color
    /// The shine on the neck. The upper one is also the app's accent color.
    let accent, lowerShine: Color

    init(stage: Int) {
        switch stage {
        case 1:
            body = Color(red: 0.58, green: 0.65, blue: 0.74)
            belly = Color(red: 0.78, green: 0.83, blue: 0.89)
            wing = Color(red: 0.40, green: 0.47, blue: 0.58)
            stripe = Color(red: 0.25, green: 0.31, blue: 0.40)
            accent = Color(red: 0.36, green: 0.80, blue: 0.64)
            lowerShine = Color(red: 0.55, green: 0.39, blue: 0.79)
        case 2:
            body = Color(red: 0.42, green: 0.57, blue: 0.80)
            belly = Color(red: 0.76, green: 0.86, blue: 0.97)
            wing = Color(red: 0.25, green: 0.37, blue: 0.60)
            stripe = .white
            accent = Color(red: 1.00, green: 0.64, blue: 0.30)
            lowerShine = Color(red: 0.90, green: 0.36, blue: 0.42)
        default:
            body = Color(red: 0.86, green: 0.84, blue: 0.96)
            belly = Color(red: 0.97, green: 0.96, blue: 1.00)
            wing = Color(red: 0.66, green: 0.61, blue: 0.86)
            stripe = Color(red: 1.00, green: 0.79, blue: 0.22)
            accent = Color(red: 0.58, green: 0.49, blue: 0.95)
            lowerShine = Color(red: 1.00, green: 0.79, blue: 0.22)
        }
        legs = Color(red: 0.94, green: 0.49, blue: 0.34)
    }
}

/// A single frame of the character.
struct CharacterView: View {
    let mood: Mood
    let stage: Int
    var worn: [ItemSlot: Badge] = [:]
    let frameIndex: Int

    private static let ink = Color(red: 0.13, green: 0.16, blue: 0.22)
    private static let ground = 184.0

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 200
            context.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 200 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            draw(CharacterArt.pose(mood, frame: frameIndex), in: context)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func draw(_ pose: CharacterPose, in context: GraphicsContext) {
        let colors = CharacterPalette(stage: stage)
        let bodyBottom = Self.ground - 18 - pose.lift

        let shadowWidth = 92 - 2 * pose.lift
        context.fill(
            Path(ellipseIn: CGRect(x: 100 - shadowWidth / 2, y: Self.ground - 4, width: shadowWidth, height: 11)),
            with: .color(.black.opacity(0.14))
        )

        for (hip, foot) in [(84.0, pose.leftFoot), (116.0, pose.rightFoot)] {
            let end = CGPoint(x: hip + foot.x, y: Self.ground - 3 - foot.y)
            var leg = Path()
            leg.move(to: CGPoint(x: hip, y: bodyBottom - 12))
            leg.addLine(to: end)
            for toe in [-9.0, 3, 14] {
                leg.move(to: end)
                leg.addLine(to: CGPoint(x: end.x + toe, y: end.y + 3))
            }
            context.stroke(leg, with: .color(colors.legs), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
        }

        var upper = context
        upper.translateBy(x: 100, y: bodyBottom)
        upper.rotate(by: .degrees(pose.lean))
        upper.translateBy(x: -100, y: -bodyBottom)

        let shape = PigeonShape(top: bodyBottom - pose.bodyHeight, height: pose.bodyHeight)
        let items = ItemArt(pose: pose, shape: shape)
        drawTail(in: upper, shape: shape, colors: colors)
        items.drawBack(worn[.back], in: upper)
        if !ItemArt.hidesCrest(worn[.head]) { drawCrest(in: upper, top: shape.top, color: colors.wing) }

        upper.fill(shape.body, with: .color(colors.body))
        var onBody = upper
        onBody.clip(to: shape.body)
        onBody.fill(
            Path(ellipseIn: CGRect(x: 70 + pose.faceShift / 2, y: shape.y(0.68), width: 60, height: shape.height * 0.29)),
            with: .color(colors.belly)
        )
        onBody.fill(shape.neckBand(from: 0.43, to: 0.515), with: .color(colors.accent))
        onBody.fill(shape.neckBand(from: 0.51, to: 0.59), with: .color(colors.lowerShine))

        items.drawNeck(worn[.neck], back: worn[.back], in: upper)
        drawWing(in: upper, shape: shape, side: -1, angle: pose.leftWing, colors: colors)
        drawWing(in: upper, shape: shape, side: 1, angle: pose.rightWing, colors: colors)
        drawFace(pose, in: upper, center: CGPoint(x: 100 + pose.faceShift, y: shape.eyes))
        items.drawEyes(worn[.eyes], in: upper)
        items.drawHead(worn[.head], in: upper)

        if let floating = pose.floating {
            drawFloating(floating.symbol, progress: floating.progress, top: shape.top, in: context)
        }
    }

    /// Small feathers on the head, one more for each stage.
    private func drawCrest(in context: GraphicsContext, top: Double, color: Color) {
        let angles: [Double] = switch stage {
        case 1: [-14]
        case 2: [-30, 4]
        default: [-44, -14, 16]
        }
        for angle in angles {
            var feather = context
            feather.translateBy(x: 100, y: top + 6)
            feather.rotate(by: .degrees(angle))
            var path = Path()
            path.move(to: CGPoint(x: -5, y: 0))
            path.addQuadCurve(to: CGPoint(x: -4, y: -22), control: CGPoint(x: -10, y: -13))
            path.addQuadCurve(to: CGPoint(x: 5, y: 0), control: CGPoint(x: 7, y: -13))
            feather.fill(path, with: .color(color))
        }
    }

    /// The tail behind the body opens like a fan as the pigeon grows.
    private func drawTail(in context: GraphicsContext, shape: PigeonShape, colors: CharacterPalette) {
        let angles: [Double] = switch stage {
        case 1: [54, 68]
        case 2: [44, 58, 72]
        default: [41, 54, 67, 80]
        }
        for angle in angles {
            var feather = context
            feather.translateBy(x: 92, y: shape.y(0.80))
            feather.rotate(by: .degrees(angle))
            feather.fill(Path(roundedRect: CGRect(x: -8, y: 0, width: 16, height: 66), cornerRadius: 8), with: .color(colors.wing))
            feather.fill(Path(roundedRect: CGRect(x: -8, y: 53, width: 16, height: 13), cornerRadius: 6.5), with: .color(colors.stripe))
        }
    }

    private func drawWing(in context: GraphicsContext, shape: PigeonShape, side: Double, angle: Double, colors: CharacterPalette) {
        var wing = context
        wing.translateBy(x: 100 + side * 41, y: shape.shoulders)
        wing.rotate(by: .degrees(angle))
        wing.scaleBy(x: side, y: 1)

        var feathers = Path()
        feathers.move(to: CGPoint(x: -3, y: -5))
        feathers.addCurve(to: CGPoint(x: 3, y: 50), control1: CGPoint(x: 26, y: 0), control2: CGPoint(x: 27, y: 36))
        feathers.addCurve(to: CGPoint(x: -3, y: -5), control1: CGPoint(x: -6, y: 34), control2: CGPoint(x: -11, y: 12))
        wing.fill(feathers, with: .color(colors.wing))

        var stripes = Path()
        stripes.move(to: CGPoint(x: 5, y: 23))
        stripes.addLine(to: CGPoint(x: 15, y: 26))
        stripes.move(to: CGPoint(x: 3, y: 34))
        stripes.addLine(to: CGPoint(x: 12, y: 37))
        wing.stroke(stripes, with: .color(colors.stripe), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }

    private func drawFace(_ pose: CharacterPose, in context: GraphicsContext, center: CGPoint) {
        for side in [-1.0, 1.0] {
            let eye = CGPoint(x: center.x + side * 17, y: center.y)
            switch pose.eyes {
            case .open:
                context.fill(Path(ellipseIn: CGRect(x: eye.x - 6.5, y: eye.y - 8, width: 13, height: 16)), with: .color(Self.ink))
                context.fill(Path(ellipseIn: CGRect(x: eye.x - 0.5, y: eye.y - 5.5, width: 5, height: 5)), with: .color(.white))
            case .closed, .happy:
                let bend = pose.eyes == .closed ? 6.0 : -9.0
                var lid = Path()
                lid.move(to: CGPoint(x: eye.x - 7, y: eye.y))
                lid.addQuadCurve(to: CGPoint(x: eye.x + 7, y: eye.y), control: CGPoint(x: eye.x, y: eye.y + bend))
                context.stroke(lid, with: .color(Self.ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        }
        // The cheeks stay on the head when it turns.
        for side in [-1.0, 1.0] {
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - pose.faceShift * 0.35 + side * 24 - 5.5, y: center.y + 9, width: 11, height: 7)),
                with: .color(Color(red: 1, green: 0.45, blue: 0.5).opacity(0.55))
            )
        }

        if pose.mouthOpen { context.fill(beak(center, y: 15, width: 7, length: 15), with: .color(Color(red: 0.80, green: 0.42, blue: 0.10))) }
        context.fill(beak(center, y: 9, width: 10, length: 14), with: .color(Color(red: 1.00, green: 0.69, blue: 0.23)))
        context.fill(Path(ellipseIn: CGRect(x: center.x - 7, y: center.y + 5, width: 14, height: 7)), with: .color(.white))
    }

    private func beak(_ center: CGPoint, y: Double, width: Double, length: Double) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: center.x - width, y: center.y + y))
        path.addQuadCurve(to: CGPoint(x: center.x + width, y: center.y + y), control: CGPoint(x: center.x, y: center.y + y - 6))
        path.addLine(to: CGPoint(x: center.x, y: center.y + y + length))
        path.closeSubpath()
        return path
    }

    private func drawFloating(_ symbol: String, progress: Double, top: Double, in context: GraphicsContext) {
        for offset in [0.0, 0.5] {
            let step = (progress + offset).truncatingRemainder(dividingBy: 1)
            var letter = context
            letter.opacity = sin(step * .pi)
            letter.draw(
                Text(symbol)
                    .font(.system(size: 14 + 12 * step, weight: .heavy, design: .rounded))
                    .foregroundStyle(CharacterPalette(stage: stage).accent),
                at: CGPoint(x: 152 + 22 * step, y: top + 14 - 34 * step)
            )
        }
    }
}

extension EnvironmentValues {
    /// What the character wears, on every screen.
    @Entry var wornItems: [ItemSlot: Badge] = [:]
}

/// The character moving on screen, with its items. Stands still when Reduce Motion is on.
struct AnimatedCharacterView: View {
    let mood: Mood
    let stage: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.wornItems) private var worn

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / CharacterArt.framesPerSecond, paused: reduceMotion)) { timeline in
            let ticks = Int(timeline.date.timeIntervalSinceReferenceDate * CharacterArt.framesPerSecond)
            CharacterView(mood: mood, stage: stage, worn: worn, frameIndex: reduceMotion ? 2 : ticks % CharacterArt.frameCount(mood))
        }
        .accessibilityElement()
        .accessibilityLabel(label)
    }

    private var label: String {
        switch mood {
        case .sleeping: "Karakterin uyukluyor"
        case .awake: "Karakterin uyanık"
        case .walking: "Karakterin yürüyor"
        case .dancing: "Karakterin dans ediyor"
        case .running: "Karakterin koşuyor"
        }
    }
}

#Preview {
    ScrollView {
        ForEach([Mood.sleeping, .awake, .walking, .dancing, .running], id: \.self) { mood in
            HStack {
                ForEach(1...3, id: \.self) { AnimatedCharacterView(mood: mood, stage: $0) }
            }
        }
    }
}
