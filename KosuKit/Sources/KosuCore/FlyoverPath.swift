import Foundation

public struct RoutePlace: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double
}

/// Where the character and the camera are at one moment of the 3D tour.
public struct FlyoverState: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let distanceMeters: Double
    /// Camera direction in degrees clockwise from north.
    public let heading: Double
    /// The camera looks at the average of the nearby route, so GPS noise does not shake it.
    public let cameraTarget: RoutePlace
}

/// Turns a recorded route into a smooth camera flight. Progress runs from 0 to 1.
public struct FlyoverPath: Sendable {
    private static let framesPerSecond = 30.0
    private static let mostDrawnPoints = 1_500

    public let duration: TimeInterval
    /// The whole route for drawing, one line per stretch between pauses.
    public let segments: [[RoutePlace]]

    private let points: [TrackPoint]
    /// Distance from the start to each point. Pauses add nothing.
    private let distances: [Double]
    private let drawn: [Int]
    private let headings: [Double]

    /// Nil when there is no route to draw.
    public init?(points: [TrackPoint]) {
        guard let first = points.first else { return nil }
        var distances = [0.0]
        var previous = first
        for point in points.dropFirst() {
            let step = point.segment == previous.segment ? previous.distance(to: point) : 0
            distances.append(distances[distances.count - 1] + step)
            previous = point
        }
        let total = distances[distances.count - 1]
        guard total > 0 else { return nil }

        self.points = points
        self.distances = distances
        duration = min(40, 15 + total / 1_000 * 2.5)

        // Long runs have thousands of points, more than the map needs to draw.
        let step = max(1, points.count / Self.mostDrawnPoints)
        drawn = points.indices.filter { index in
            index % step == 0 || index == points.count - 1
                || points[index].segment != points[index + 1].segment
                || points[index].segment != points[max(0, index - 1)].segment
        }
        segments = Self.group(drawn.map { points[$0] })
        headings = Self.smoothHeadings(points: points, distances: distances, frames: Int(duration * Self.framesPerSecond))
    }

    public func state(at progress: Double) -> FlyoverState {
        let progress = min(1, max(0, progress))
        let distance = progress * distances[distances.count - 1]
        let place = Self.place(at: distance, points: points, distances: distances)

        let nearby = [-40.0, -20, 0, 20, 40].map { Self.place(at: distance + $0, points: points, distances: distances) }
        let frame = progress * Double(headings.count - 1)
        let index = min(Int(frame), headings.count - 1)
        let next = min(index + 1, headings.count - 1)
        let heading = headings[index] + Self.turn(from: headings[index], to: headings[next]) * (frame - Double(index))

        return FlyoverState(
            latitude: place.latitude, longitude: place.longitude, distanceMeters: distance,
            heading: Self.normalized(heading),
            cameraTarget: RoutePlace(
                latitude: nearby.map(\.latitude).reduce(0, +) / Double(nearby.count),
                longitude: nearby.map(\.longitude).reduce(0, +) / Double(nearby.count)
            )
        )
    }

    /// The part of the route behind the character, one line per stretch between pauses.
    public func travelled(until progress: Double) -> [[RoutePlace]] {
        let distance = min(1, max(0, progress)) * distances[distances.count - 1]
        var lines = Self.group(drawn.prefix { distances[$0] <= distance }.map { points[$0] })
        if !lines.isEmpty {
            lines[lines.count - 1].append(Self.place(at: distance, points: points, distances: distances))
        }
        return lines
    }

    private static func group(_ points: [TrackPoint]) -> [[RoutePlace]] {
        points.chunked { $0.segment == $1.segment }
            .map { $0.map { RoutePlace(latitude: $0.latitude, longitude: $0.longitude) } }
    }

    private static func place(at distance: Double, points: [TrackPoint], distances: [Double]) -> RoutePlace {
        // Binary search for the last point at or before the distance.
        var low = 0
        var high = distances.count
        while low < high {
            let middle = (low + high) / 2
            if distances[middle] <= distance { low = middle + 1 } else { high = middle }
        }
        let index = max(0, low - 1)
        let from = points[index]
        guard distance > 0, index + 1 < points.count else {
            return RoutePlace(latitude: from.latitude, longitude: from.longitude)
        }
        let to = points[index + 1]
        let part = (distance - distances[index]) / (distances[index + 1] - distances[index])
        return RoutePlace(
            latitude: from.latitude + (to.latitude - from.latitude) * part,
            longitude: from.longitude + (to.longitude - from.longitude) * part
        )
    }

    /// One heading per frame. The camera eases toward the route's direction and never spins fast.
    private static func smoothHeadings(points: [TrackPoint], distances: [Double], frames: Int) -> [Double] {
        let total = distances[distances.count - 1]
        var result: [Double] = []
        for frame in 0...frames {
            let distance = total * Double(frame) / Double(frames)
            let behind = place(at: max(0, distance - 30), points: points, distances: distances)
            let ahead = place(at: min(total, distance + 30), points: points, distances: distances)
            let target = bearing(from: behind, to: ahead)
            guard let last = result.last else {
                result.append(target ?? 0)
                continue
            }
            let change = target.map { turn(from: last, to: $0) * 0.08 } ?? 0
            result.append(normalized(last + min(3, max(-3, change))))
        }
        return result
    }

    /// Nil when the places are too close together to have a direction.
    private static func bearing(from: RoutePlace, to: RoutePlace) -> Double? {
        let north = to.latitude - from.latitude
        let east = (to.longitude - from.longitude) * cos(from.latitude * .pi / 180)
        guard hypot(north, east) > 1e-5 else { return nil }
        return normalized(atan2(east, north) * 180 / .pi)
    }

    /// The shorter way round, from -180 to 180 degrees.
    private static func turn(from: Double, to: Double) -> Double {
        let difference = normalized(to - from)
        return difference > 180 ? difference - 360 : difference
    }

    private static func normalized(_ degrees: Double) -> Double {
        let rest = degrees.truncatingRemainder(dividingBy: 360)
        return rest < 0 ? rest + 360 : rest
    }
}

private extension Array {
    /// Splits the array wherever two neighbors do not belong together.
    func chunked(by belongTogether: (Element, Element) -> Bool) -> [[Element]] {
        reduce(into: []) { groups, element in
            if let last = groups.last?.last, belongTogether(last, element) {
                groups[groups.count - 1].append(element)
            } else {
                groups.append([element])
            }
        }
    }
}
