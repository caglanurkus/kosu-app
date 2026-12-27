import CoreGraphics
import Foundation
import KosuCore
import Testing

private let metersPerDegree = 6_371_000 * Double.pi / 180

/// A point given in meters east and north of a place at this latitude.
private func point(_ east: Double, _ north: Double, segment: Int = 0, latitude: Double = 41) -> TrackPoint {
    TrackPoint(
        latitude: latitude + north / metersPerDegree,
        longitude: 29 + east / (metersPerDegree * cos(latitude * .pi / 180)),
        altitude: 40, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 1_798_000_000), segment: segment
    )
}

private func isClose(_ a: CGPoint?, _ x: Double, _ y: Double) -> Bool {
    guard let a else { return false }
    return abs(a.x - x) < 0.001 && abs(a.y - y) < 0.001
}

@Test(arguments: [0.0, 41, 60, -35])
func keepsProportions(latitude: Double) throws {
    let corners = [(0.0, 0.0), (1_000, 0), (1_000, 500), (0, 500)].map { point($0, $1, latitude: latitude) }
    let line = try #require(RouteShape(points: corners)).segments[0]
    // Twice as wide as high, centered, north up.
    #expect(isClose(line[0], 0, 0.75))
    #expect(isClose(line[1], 1, 0.75))
    #expect(isClose(line[2], 1, 0.25))
    #expect(isClose(line[3], 0, 0.25))
}

@Test func straightRouteIsCentered() throws {
    let shape = try #require(RouteShape(points: [point(0, 0), point(0, 800)]))
    #expect(isClose(shape.segments[0][0], 0.5, 1))
    #expect(isClose(shape.segments[0][1], 0.5, 0))
}

@Test func positionFollowsDistance() throws {
    // 300 m in one step, then 100 m: halfway is by distance, not by point.
    let shape = try #require(RouteShape(points: [point(0, 0), point(300, 0), point(400, 0)]))
    #expect(isClose(shape.position(at: 0), 0, 0.5))
    #expect(isClose(shape.position(at: 0.5), 0.5, 0.5))
    #expect(isClose(shape.position(at: 0.9), 0.9, 0.5))
    #expect(isClose(shape.position(at: 1), 1, 0.5))
    #expect(shape.position(at: -1) == shape.position(at: 0))
    #expect(shape.position(at: 2) == shape.position(at: 1))
}

@Test func pauseLeavesAGap() throws {
    // Two 200 m stretches with 600 m between them.
    let shape = try #require(RouteShape(points: [
        point(0, 0), point(200, 0), point(800, 0, segment: 1), point(1_000, 0, segment: 1),
    ]))
    #expect(shape.drawn(upTo: 1).count == 2)
    #expect(shape.drawn(upTo: 0.4).count == 1)
    #expect(isClose(shape.position(at: 0.25), 0.1, 0.5))
    #expect(isClose(shape.position(at: 0.75), 0.9, 0.5))
}

@Test func drawnLineEndsAtTheRunner() throws {
    let shape = try #require(RouteShape(points: [
        point(0, 0), point(200, 100), point(250, 400), point(700, 300, segment: 1), point(900, 0, segment: 1),
    ]))
    #expect(shape.drawn(upTo: 1) == shape.segments)
    for frame in 0...41 {
        let progress = Double(frame) / 41
        #expect(shape.drawn(upTo: progress).last?.last == shape.position(at: progress))
    }
}

@Test func stretchWithoutMovementIsLeftOut() throws {
    let shape = try #require(RouteShape(points: [
        point(5_000, 0), point(0, 0, segment: 1), point(100, 0, segment: 1),
    ]))
    #expect(shape.segments.count == 1)
    #expect(isClose(shape.position(at: 0), 0, 0.5))
}

@Test func nothingToDraw() {
    #expect(RouteShape(points: []) == nil)
    #expect(RouteShape(points: [point(0, 0)]) == nil)
    #expect(RouteShape(points: [point(0, 0), point(0, 0), point(0, 0)]) == nil)
    #expect(RouteShape(points: [point(0, 0), point(100, 0, segment: 1)]) == nil)
}
