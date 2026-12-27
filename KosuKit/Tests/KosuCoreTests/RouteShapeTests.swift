import Foundation
import Testing
@testable import KosuCore

/// Places given in meters east and north of a point at 41° north.
private func route(_ places: [(east: Double, north: Double, segment: Int)]) -> [TrackPoint] {
    let metersPerDegree = 6_371_000 * Double.pi / 180
    return places.enumerated().map { index, place in
        TrackPoint(
            latitude: 41 + place.north / metersPerDegree,
            longitude: 29 + place.east / metersPerDegree / cos(41 * Double.pi / 180),
            altitude: 0, horizontalAccuracy: 5,
            timestamp: Date(timeIntervalSince1970: Double(index) * 100), segment: place.segment
        )
    }
}

private func isClose(_ a: CGPoint, _ x: Double, _ y: Double) -> Bool { abs(a.x - x) < 0.02 && abs(a.y - y) < 0.02 }

@Test func shapeKeepsItsProportions() throws {
    let shape = try #require(RouteShape(points: route([(0, 0, 0), (1_000, 0, 0), (1_000, 500, 0)])))
    #expect(abs(shape.size.width - 1) < 0.02)
    #expect(abs(shape.size.height - 0.5) < 0.02)
    // North is up, so the start is at the bottom left.
    #expect(isClose(shape.segments[0][0], 0, 0.5))
    #expect(isClose(shape.segments[0][2], 1, 0))
}

@Test func shapeMovesAlongByDistance() throws {
    let shape = try #require(RouteShape(points: route([(0, 0, 0), (1_000, 0, 0), (1_000, 500, 0)])))
    #expect(isClose(shape.position(at: 0), 0, 0.5))
    #expect(isClose(shape.position(at: 1.0 / 3), 0.5, 0.5))
    #expect(isClose(shape.position(at: 1), 1, 0))
    #expect(shape.position(at: -1) == shape.position(at: 0))
    #expect(shape.position(at: 2) == shape.position(at: 1))
}

@Test func aPauseLeavesAGap() throws {
    let shape = try #require(RouteShape(points: route([(0, 0, 0), (300, 0, 0), (700, 0, 1), (1_000, 0, 1)])))
    #expect(shape.drawn(upTo: 1).count == 2)
    #expect(shape.drawn(upTo: 0.25).count == 1)
    #expect(isClose(try #require(shape.drawn(upTo: 0.75).last?.last), 0.85, 0))
}

@Test func nothingToDrawGivesNoShape() {
    #expect(RouteShape(points: []) == nil)
    #expect(RouteShape(points: route([(0, 0, 0)])) == nil)
    #expect(RouteShape(points: route([(5, 5, 0), (5, 5, 0), (5, 5, 0)])) == nil)
}

@Test func longRoutesAreThinnedOut() throws {
    let shape = try #require(RouteShape(points: route((0...8_000).map { (Double($0) * 5, 0, 0) })))
    #expect(shape.segments[0].count < 1_100)
    #expect(isClose(shape.position(at: 1), 1, 0))
}
