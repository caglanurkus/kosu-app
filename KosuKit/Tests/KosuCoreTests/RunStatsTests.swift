import Foundation
import KosuCore
import Testing

private let warsaw: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    calendar.firstWeekday = 1 // Sunday, to show that weeks still start on Monday.
    return calendar
}()

private let start = Date(timeIntervalSince1970: 1_798_000_000)
private let metersPerDegree = 6_371_000 * Double.pi / 180

/// A run going north. Each leg is run at one speed; a pause follows it if given.
private func run(_ legs: [(meters: Double, seconds: Double, pause: Double)]) -> RunSummary {
    var points: [TrackPoint] = []
    var north = 0.0
    var clock = 0.0
    var segment = 0
    func add() {
        points.append(TrackPoint(
            latitude: 41 + north / metersPerDegree, longitude: 29, altitude: 40,
            horizontalAccuracy: 5, timestamp: start.addingTimeInterval(clock), segment: segment
        ))
    }
    add()
    for leg in legs {
        let steps = Int(leg.meters / 10)
        for _ in 0..<steps {
            north += 10
            clock += leg.seconds / Double(steps)
            add()
        }
        if leg.pause > 0 {
            clock += leg.pause
            segment += 1
            north += 300 // Moving while paused must not count.
            add()
        }
    }
    let duration = legs.reduce(0) { $0 + $1.seconds }
    let meters = legs.reduce(0) { $0 + $1.meters }
    return RunSummary(id: UUID(), startedAt: start, duration: duration, distanceMeters: meters, isEstimated: false, points: points)
}

private func run(on date: DateComponents, meters: Double, isEstimated: Bool = false) -> RunSummary {
    RunSummary(
        id: UUID(), startedAt: warsaw.date(from: date)!, duration: 1_800,
        distanceMeters: meters, isEstimated: isEstimated, points: []
    )
}

private func isClose(_ value: Double, _ expected: Double) -> Bool { abs(value - expected) < 0.5 }

@Test func steadyRunHasEvenSplits() {
    let splits = RunStats.splits(run([(2_500, 750, 0)]))
    #expect(splits.map(\.kilometer) == [1, 2, 3])
    #expect(zip(splits, [1_000.0, 1_000, 500]).allSatisfy { isClose($0.meters, $1) })
    #expect(zip(splits, [300.0, 300, 150]).allSatisfy { isClose($0.duration, $1) })
    #expect(splits.allSatisfy { isClose($0.paceSecondsPerKm, 300) })
}

@Test func splitsLeaveOutPauses() {
    // Paused for ten minutes in the middle of the second kilometer.
    let splits = RunStats.splits(run([(1_500, 450, 600), (500, 150, 0)]))
    #expect(splits.count == 2)
    #expect(splits.allSatisfy { isClose($0.meters, 1_000) && isClose($0.duration, 300) })
}

@Test func wholeKilometersLeaveNoTinySplit() {
    #expect(RunStats.splits(run([(3_000, 900, 0)])).count == 3)
}

@Test func fastestStretchCanStartAnywhere() throws {
    // The quick kilometer runs from 500 m to 1,500 m, across two splits.
    let run = run([(500, 200, 0), (1_000, 240, 0), (500, 200, 0)])
    #expect(isClose(try #require(RunStats.fastest(meters: 1_000, in: run)), 240))
    #expect(isClose(try #require(RunStats.fastest(meters: 1_505, in: run)), 442))
}

@Test(arguments: [1_130.0, 1_370, 2_710, 4_990])
func fastestStretchCanBeTheFinish(slowMeters: Double) throws {
    let run = run([(slowMeters, slowMeters * 0.4, 0), (1_000, 240, 0)])
    #expect(abs(try #require(RunStats.fastest(meters: 1_000, in: run)) - 240) < 0.001)
}

@Test func fastestLeavesOutPauses() throws {
    let run = run([(600, 180, 900), (600, 180, 0)])
    #expect(isClose(try #require(RunStats.fastest(meters: 1_000, in: run)), 300))
}

@Test func shortRunHasNoFastestTime() {
    #expect(RunStats.fastest(meters: 1_000, in: run([(900, 300, 0)])) == nil)
}

@Test func estimatedRunsHaveNoSplitsOrRecords() {
    let estimated = run(on: DateComponents(year: 2026, month: 12, day: 28), meters: 8_000, isEstimated: true)
    let measured = run(on: DateComponents(year: 2026, month: 12, day: 28), meters: 5_000)
    #expect(RunStats.splits(estimated).isEmpty)
    #expect(RunStats.fastest(meters: 1_000, in: estimated) == nil)
    #expect(RunStats.longest([estimated, measured]) == measured)
    #expect(RunStats.longest([estimated]) == nil)
}

@Test func weeksStartOnMonday() {
    let weeks = RunStats.weeklyMeters([
        run(on: DateComponents(year: 2026, month: 12, day: 28, hour: 0, minute: 1), meters: 3_000),
        run(on: DateComponents(year: 2026, month: 12, day: 27, hour: 23, minute: 59), meters: 5_000),
        run(on: DateComponents(year: 2026, month: 12, day: 21), meters: 1_000, isEstimated: true),
    ], calendar: warsaw)
    #expect(weeks.map(\.weekStart) == [DayKey(year: 2026, month: 12, day: 21), DayKey(year: 2026, month: 12, day: 28)])
    #expect(weeks.map(\.meters) == [6_000, 3_000])
}

@Test func weeksWithoutRunsAreZero() {
    // Clocks go forward on 28 March 2027, inside this range.
    let weeks = RunStats.weeklyMeters([
        run(on: DateComponents(year: 2027, month: 3, day: 24), meters: 4_000),
        run(on: DateComponents(year: 2027, month: 4, day: 7), meters: 2_000),
    ], calendar: warsaw)
    #expect(weeks.map(\.weekStart) == [
        DayKey(year: 2027, month: 3, day: 22), DayKey(year: 2027, month: 3, day: 29), DayKey(year: 2027, month: 4, day: 5),
    ])
    #expect(weeks.map(\.meters) == [4_000, 0, 2_000])
    #expect(RunStats.weeklyMeters([], calendar: warsaw).isEmpty)
}
