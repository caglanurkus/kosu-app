import CoreGraphics
import Foundation

/// The route as a plain drawing, without a map or coordinates, so a shared
/// image does not show where the run was.
public struct RouteShape: Sendable {
    /// One line per stretch between pauses. The longer side of the route fills
    /// 0...1 and the shorter one is centered. y points down.
    public let segments: [[CGPoint]]

    /// Length of each line, in the same unit as the points.
    private let lengths: [Double]

    /// Returns nil when there is no line to draw.
    public init?(points: [TrackPoint]) {
        // Points are in time order, so each segment is one unbroken stretch.
        var stretches: [[TrackPoint]] = []
        for point in points {
            if let last = stretches.last?.last, last.segment == point.segment {
                stretches[stretches.count - 1].append(point)
            } else {
                stretches.append([point])
            }
        }
        // A stretch where the runner never moved has no line.
        stretches.removeAll { stretch in
            stretch.allSatisfy { $0.latitude == stretch[0].latitude && $0.longitude == stretch[0].longitude }
        }

        let latitudes = stretches.joined().map(\.latitude)
        let longitudes = stretches.joined().map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max() else { return nil }

        // A degree of longitude gets shorter away from the equator.
        let shrink = cos((south + north) / 2 * .pi / 180)
        let width = (east - west) * shrink
        let height = north - south
        let size = max(width, height)
        guard size > 0 else { return nil }

        let segments = stretches.map { stretch in
            stretch.map { point in
                CGPoint(
                    x: ((point.longitude - west) * shrink + (size - width) / 2) / size,
                    y: ((north - point.latitude) + (size - height) / 2) / size
                )
            }
        }
        self.segments = segments
        lengths = segments.map { line in
            zip(line, line.dropFirst()).reduce(0) { $0 + Self.distance($1.0, $1.1) }
        }
    }

    /// Where the runner is after this share of the distance, from 0 to 1.
    public func position(at progress: Double) -> CGPoint {
        // `drawn` always has a line with a point, because the route has one.
        drawn(upTo: progress).last!.last!
    }

    /// The part of the route behind the runner, from 0 to 1. Ends at `position(at:)`.
    public func drawn(upTo progress: Double) -> [[CGPoint]] {
        guard progress < 1 else { return segments }
        var remaining = max(0, progress) * lengths.reduce(0, +)
        var drawn: [[CGPoint]] = []
        for (line, length) in zip(segments, lengths) {
            if remaining > length {
                drawn.append(line)
                remaining -= length
            } else {
                drawn.append(Self.start(of: line, length: remaining))
                break
            }
        }
        return drawn
    }

    private static func start(of line: [CGPoint], length: Double) -> [CGPoint] {
        var remaining = length
        var result = [line[0]]
        for (from, to) in zip(line, line.dropFirst()) {
            let step = distance(from, to)
            if remaining < step {
                let share = remaining / step
                if share > 0 {
                    result.append(CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share))
                }
                break
            }
            result.append(to)
            remaining -= step
        }
        return result
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> Double {
        hypot(b.x - a.x, b.y - a.y)
    }
}
