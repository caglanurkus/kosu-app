import KosuCore
import SwiftUI

/// One frame of the shared animation: the route being drawn with the character at its tip.
/// Shows only the shape of the route, without a map, a place name or a date.
struct ShareCardView: View {
    static let side = 360.0
    static let frameCount = 42
    nonisolated static let frameDelay = 0.08
    /// The route is complete here. The character dances for the rest.
    private static let arrival = 31

    let run: RunSummary
    /// Nil for runs without a route. The character then runs on the spot.
    let shape: RouteShape?
    let stage: Int
    let worn: [ItemSlot: Badge]
    let frame: Int

    var body: some View {
        VStack(spacing: 0) {
            picture
                .frame(height: 242)
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(RunFormat.kilometers(run.distanceMeters * share))
                        .font(.system(size: 54, weight: .black, design: .rounded))
                    Text(run.isEstimated ? "km (tahmini)" : "km")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(colors.accent)
                }
                .frame(height: 54)
                HStack(spacing: 22) {
                    metric("stopwatch.fill", RunFormat.duration(run.duration * share))
                    metric("speedometer", "\(RunFormat.pace(run.paceSecondsPerKm)) /km")
                }
            }
            .monospacedDigit()
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .frame(width: Self.side, height: Self.side)
        .background(LinearGradient(
            colors: [Color(red: 0.09, green: 0.12, blue: 0.18), Color(red: 0.04, green: 0.05, blue: 0.08)],
            startPoint: .top, endPoint: .bottom
        ))
        // The picture must look the same whatever the phone's text size is.
        .dynamicTypeSize(.large)
    }

    private var colors: CharacterPalette { CharacterPalette(stage: stage) }
    private var progress: Double { min(1, Double(frame) / Double(Self.arrival)) }
    private var share: Double { shape == nil ? 1 : progress }

    @ViewBuilder
    private var picture: some View {
        if let shape {
            let area = CGRect(x: 48, y: 88, width: Self.side - 96, height: 138)
            let scale = min(area.width / max(shape.size.width, 0.001), area.height / max(shape.size.height, 0.001))
            let origin = CGPoint(
                x: area.midX - shape.size.width * scale / 2,
                y: area.midY - shape.size.height * scale / 2
            )
            let tip = shape.position(at: progress)
            ZStack(alignment: .topLeading) {
                line(shape.segments, scale, origin)
                    .stroke(.white.opacity(0.18), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                line(shape.drawn(upTo: progress), scale, origin)
                    .stroke(colors.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                character(progress < 1 ? .running : .dancing, frame: frame)
                    .frame(width: 88, height: 88)
                    // Its feet are a little above the bottom of the drawing.
                    .position(x: origin.x + tip.x * scale, y: origin.y + tip.y * scale - 37)
            }
        } else {
            // Five whole strides fit the loop, so it does not jump.
            character(.running, frame: frame * 5 * CharacterArt.frameCount(.running) / Self.frameCount)
                .frame(width: 210, height: 210)
                .padding(.top, 20)
        }
    }

    private func character(_ mood: Mood, frame: Int) -> some View {
        CharacterView(mood: mood, stage: stage, worn: worn, frameIndex: frame)
    }

    private func line(_ segments: [[CGPoint]], _ scale: Double, _ origin: CGPoint) -> Path {
        Path { path in
            for segment in segments {
                path.addLines(segment.map { CGPoint(x: origin.x + $0.x * scale, y: origin.y + $0.y * scale) })
            }
        }
    }

    private func metric(_ icon: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(colors.accent)
            Text(value)
        }
        .font(.system(size: 19, weight: .bold, design: .rounded))
    }
}
