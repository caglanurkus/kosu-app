import CoreGraphics
import Foundation

/// The outline of a route without any place in it, so it can be shared.
/// The longer side runs from 0 to 1, and y grows downwards.
public struct RouteShape: Sendable {
    private static let mostPoints = 1_000

    /// One line for each stretch between pauses.
    public let segments: [[CGPoint]]
    public let size: CGSize
    private let totalLength: Double

    /// Nil when there is no line to draw.
    public init?(points: [TrackPoint]) {
        guard let south = points.map(\.latitude).min(), let north = points.map(\.latitude).max(),
              let west = points.map(\.longitude).min(), let east = points.map(\.longitude).max() else { return nil }
        // Degrees of longitude get narrower away from the equator.
        let narrowing = cos((south + north) / 2 * .pi / 180)
        let width = (east - west) * narrowing, height = north - south
        let longest = max(width, height)
        guard longest > 0 else { return nil }

        let step = max(1, points.count / Self.mostPoints)
        var lines: [[CGPoint]] = []
        for (_, stretch) in Dictionary(grouping: points, by: \.segment).sorted(by: { $0.key < $1.key }) {
            let kept = stretch.indices.filter { $0 % step == 0 || $0 == stretch.count - 1 }
            guard kept.count > 1 else { continue }
            lines.append(kept.map { index in
                let x: Double = (stretch[index].longitude - west) * narrowing / longest
                let y: Double = (north - stretch[index].latitude) / longest
                return CGPoint(x: x, y: y)
            })
        }
        segments = lines
        size = CGSize(width: width / longest, height: height / longest)
        totalLength = lines.reduce(0) { $0 + Self.length($1) }
        guard totalLength > 0 else { return nil }
    }

    public func position(at progress: Double) -> CGPoint {
        drawn(upTo: progress).last?.last ?? segments[0][0]
    }

    /// The part of the route covered so far, measured by distance.
    public func drawn(upTo progress: Double) -> [[CGPoint]] {
        guard progress < 1 else { return segments }
        var left = max(0, progress) * totalLength
        var lines: [[CGPoint]] = []
        for segment in segments {
            var line = [segment[0]]
            for (from, to) in zip(segment, segment.dropFirst()) {
                let step = hypot(to.x - from.x, to.y - from.y)
                guard step < left else {
                    let share = step > 0 ? left / step : 0
                    line.append(CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share))
                    return lines + [line]
                }
                left -= step
                line.append(to)
            }
            lines.append(line)
        }
        return lines
    }

    private static func length(_ line: [CGPoint]) -> Double {
        zip(line, line.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }
}
