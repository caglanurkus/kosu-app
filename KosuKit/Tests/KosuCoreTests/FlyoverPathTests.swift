import Foundation
import KosuCore
import Testing

private let start = Date(timeIntervalSince1970: 1_798_000_000)
private let metersPerDegree = 6_371_000 * Double.pi / 180

/// A route from positions in meters east and north of a point in Istanbul.
private func route(_ places: [(east: Double, north: Double, segment: Int)]) -> [TrackPoint] {
    places.enumerated().map { index, place in
        TrackPoint(
            latitude: 41 + place.north / metersPerDegree,
            longitude: 29 + place.east / (metersPerDegree * cos(41 * Double.pi / 180)),
            altitude: 0, horizontalAccuracy: 5,
            timestamp: start.addingTimeInterval(Double(index) * 3), segment: place.segment
        )
    }
}

private func line(meters: Int, heading: Double) -> [TrackPoint] {
    let angle = heading * .pi / 180
    return route(stride(from: 0, through: meters, by: 10).map { (Double($0) * sin(angle), Double($0) * cos(angle), 0) })
}

private func turn(_ a: Double, _ b: Double) -> Double {
    abs((b - a + 540).truncatingRemainder(dividingBy: 360) - 180)
}

/// Largest change of heading between two frames at 30 frames per second.
private func sharpestTurn(_ path: FlyoverPath) -> Double {
    let frames = Int(path.duration * 30)
    let headings = (0...frames).map { path.state(at: Double($0) / Double(frames)).heading }
    return zip(headings, headings.dropFirst()).map(turn).max() ?? 0
}

@Test func startsAndEndsOnTheRoute() throws {
    let points = line(meters: 1_000, heading: 0)
    let path = try #require(FlyoverPath(points: points))
    #expect(abs(path.state(at: 0).latitude - points[0].latitude) < 1e-7)
    #expect(abs(path.state(at: 1).latitude - points[100].latitude) < 1e-7)
    #expect(path.state(at: -1) == path.state(at: 0))
    #expect(path.state(at: 2) == path.state(at: 1))
}

@Test func progressIsEvenOverDistance() throws {
    // Points close together at first, far apart later.
    let points = route((0...50).map { (0, Double($0) * 5, 0) } + (1...10).map { (0, 250 + Double($0) * 75, 0) })
    let path = try #require(FlyoverPath(points: points))
    #expect(abs(path.state(at: 0.5).distanceMeters - 500) < 2)
    #expect(abs((path.state(at: 0.5).latitude - 41) * metersPerDegree - 500) < 2)
}

@Test func looksAlongTheRoute() throws {
    let path = try #require(FlyoverPath(points: line(meters: 1_000, heading: 90)))
    for progress in [0, 0.5, 1] { #expect(turn(path.state(at: progress).heading, 90) < 1) }
}

@Test func turnsSmoothlyAtCorners() throws {
    let corner = route((0...50).map { (0, Double($0) * 10, 0) } + (1...50).map { (Double($0) * 10, 500, 0) })
    let path = try #require(FlyoverPath(points: corner))
    #expect(sharpestTurn(path) <= 10)
    #expect(turn(path.state(at: 0.1).heading, 0) < 5)
    #expect(turn(path.state(at: 0.9).heading, 90) < 5)
}

@Test func turnsSmoothlyWhenRunningBack() throws {
    let there = (0...100).map { (0.0, Double($0) * 10, 0) }
    let path = try #require(FlyoverPath(points: route(there + there.reversed().dropFirst())))
    #expect(sharpestTurn(path) <= 10)
    #expect(turn(path.state(at: 0.95).heading, 180) < 5)
}

@Test func takesTheShortWayAcrossNorth() throws {
    let first = (0...50).map { (-Double($0) * 10 * sin(10 * Double.pi / 180), Double($0) * 10 * cos(10 * Double.pi / 180), 0) }
    let corner = first.last!
    let second = (1...50).map { (corner.0 + Double($0) * 10 * sin(10 * Double.pi / 180), corner.1 + Double($0) * 10 * cos(10 * Double.pi / 180), 0) }
    let path = try #require(FlyoverPath(points: route(first + second)))
    for step in 0...100 { #expect(turn(path.state(at: Double(step) / 100).heading, 0) < 12) }
}

@Test func pauseGapAddsNoDistance() throws {
    let points = route((0...20).map { (0, Double($0) * 10, 0) } + (0...20).map { (0, 1_000 + Double($0) * 10, 1) })
    let path = try #require(FlyoverPath(points: points))
    #expect(abs(path.state(at: 1).distanceMeters - 400) < 1)
    #expect(path.segments.map(\.count) == [21, 21])
}

@Test func nothingToFly() {
    #expect(FlyoverPath(points: []) == nil)
    #expect(FlyoverPath(points: line(meters: 0, heading: 0)) == nil)
    let place = line(meters: 0, heading: 0)[0]
    #expect(FlyoverPath(points: [place, place]) == nil)
}

@Test(arguments: [(200, 15.0...17.0), (5_000, 25.0...30.0), (42_200, 40.0...40.0)])
func longerRunsFlyLongerUpToALimit(meters: Int, expected: ClosedRange<Double>) throws {
    #expect(expected.contains(try #require(FlyoverPath(points: line(meters: meters, heading: 0))).duration))
}

@Test func travelledRouteGrowsWithProgress() throws {
    let points = route((0...20).map { (0, Double($0) * 10, 0) } + (0...20).map { (0, 1_000 + Double($0) * 10, 1) })
    let path = try #require(FlyoverPath(points: points))
    #expect(path.travelled(until: 0.25).count == 1)
    #expect(path.travelled(until: 0.75).count == 2)
    #expect(path.travelled(until: 0.75)[1].last?.latitude == path.state(at: 0.75).latitude)
}
