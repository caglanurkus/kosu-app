import Foundation
import Testing
@testable import KosuCore

private let start = Date(timeIntervalSince1970: 1_800_000_000)
private let metersPerDegree = 6_371_000 * Double.pi / 180

/// A stretch of running north: a point every 10 meters.
private struct Stretch {
    var meters: Double
    var secondsPerKm: Double
    var restBefore: TimeInterval = 0
}

private func run(_ stretches: [Stretch], isEstimated: Bool = false, startedAt: Date = start, climbPerKm: Double = 0) -> RunSummary {
    var points: [TrackPoint] = []
    var (meters, time, active) = (0.0, 0.0, 0.0)
    for (segment, stretch) in stretches.enumerated() {
        time += stretch.restBefore
        for step in 0...Int(stretch.meters / 10) {
            let done = Double(step) * 10
            points.append(TrackPoint(
                latitude: (meters + done) / metersPerDegree, longitude: 21,
                altitude: 100 + (meters + done) / 1_000 * climbPerKm, horizontalAccuracy: 5,
                timestamp: startedAt.addingTimeInterval(time + done / 1_000 * stretch.secondsPerKm), segment: segment
            ))
        }
        meters += stretch.meters
        time += stretch.meters / 1_000 * stretch.secondsPerKm
        active += stretch.meters / 1_000 * stretch.secondsPerKm
    }
    return RunSummary(
        id: UUID(), startedAt: startedAt, duration: active, distanceMeters: meters,
        isEstimated: isEstimated, points: isEstimated ? [] : points
    )
}

private func isClose(_ a: Double?, _ b: Double, within tolerance: Double = 0.5) -> Bool {
    a.map { abs($0 - b) < tolerance } ?? false
}

@Test func splitsASteadyRunIntoKilometers() {
    let splits = RunStats.splits(run([Stretch(meters: 2_500, secondsPerKm: 300)]))
    #expect(splits.map(\.kilometer) == [1, 2, 3])
    #expect(isClose(splits.last?.meters, 500))
    #expect(isClose(splits[0].duration, 300) && isClose(splits[1].duration, 300) && isClose(splits[2].duration, 150))
    #expect(isClose(splits[2].paceSecondsPerKm, 300))
}

@Test func leavesOutATinyLastSplit() {
    #expect(RunStats.splits(run([Stretch(meters: 2_000, secondsPerKm: 300)])).count == 2)
}

@Test func pausesDoNotCountInSplits() {
    let splits = RunStats.splits(run([
        Stretch(meters: 500, secondsPerKm: 300),
        Stretch(meters: 500, secondsPerKm: 300, restBefore: 600),
    ]))
    #expect(splits.count == 1)
    #expect(isClose(splits.first?.duration, 300))
}

@Test func estimatedRunsHaveNoDetails() {
    let estimated = run([Stretch(meters: 3_000, secondsPerKm: 300)], isEstimated: true)
    #expect(RunStats.splits(estimated).isEmpty)
    #expect(RunStats.profile(estimated).isEmpty)
    #expect(RunStats.fastest(meters: 1_000, in: estimated) == nil)
}

@Test func findsTheFastestStretchAnywhereInTheRun() {
    // The fast kilometer starts in the middle of a split.
    let summary = run([
        Stretch(meters: 1_500, secondsPerKm: 360),
        Stretch(meters: 1_000, secondsPerKm: 240),
        Stretch(meters: 700, secondsPerKm: 360),
    ])
    #expect(isClose(RunStats.fastest(meters: 1_000, in: summary), 240))
}

@Test func aShorterRunHasNoFastestTime() {
    #expect(RunStats.fastest(meters: 5_000, in: run([Stretch(meters: 4_990, secondsPerKm: 300)])) == nil)
}

@Test func profileFollowsPaceAndHeight() {
    let profile = RunStats.profile(run([Stretch(meters: 3_000, secondsPerKm: 300)], climbPerKm: 20))
    #expect(profile.count > 10 && profile.count <= 101)
    #expect(profile.allSatisfy { isClose($0.paceSecondsPerKm, 300, within: 2) })
    #expect(isClose(profile.first?.meters, 0) && isClose(profile.last?.meters, 3_000))
    #expect(isClose(profile.first?.altitude, 100, within: 3) && isClose(profile.last?.altitude, 160, within: 3))
}

@Test func profileSurvivesOddRoutes() {
    let still = RunSummary(id: UUID(), startedAt: start, duration: 60, distanceMeters: 300, isEstimated: false, points: [])
    #expect(RunStats.profile(still).isEmpty)
    #expect(RunStats.splits(still).isEmpty)
}

@Test func weeksStartOnMonday() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    calendar.firstWeekday = 1
    func date(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }
    let runs = [
        run([Stretch(meters: 1_000, secondsPerKm: 300)], startedAt: date(21, 0, 1)),
        run([Stretch(meters: 3_000, secondsPerKm: 300)], startedAt: date(20, 23, 59)),
        run([Stretch(meters: 2_000, secondsPerKm: 300)], startedAt: date(27, 23, 59)),
    ]
    let weeks = RunStats.weeklyMeters(runs, calendar: calendar)
    #expect(weeks.map(\.weekStart) == [DayKey(year: 2026, month: 12, day: 14), DayKey(year: 2026, month: 12, day: 21)])
    #expect(weeks.map(\.meters) == [3_000, 3_000])
}

@Test func recordsIgnoreEstimatedRuns() {
    let slow = run([Stretch(meters: 6_000, secondsPerKm: 360)])
    let fast = run([Stretch(meters: 1_200, secondsPerKm: 250)])
    let records = RunStats.records([slow, fast, run([Stretch(meters: 20_000, secondsPerKm: 100)], isEstimated: true)])
    #expect(records.longest?.runID == slow.id)
    #expect(isClose(records.longest?.value, 6_000))
    #expect(records.fastest1k?.runID == fast.id)
    #expect(isClose(records.fastest1k?.value, 250))
    #expect(records.fastest5k?.runID == slow.id)
    #expect(isClose(records.fastest5k?.value, 1_800, within: 1))
}

@Test func noRunsNoRecords() {
    #expect(RunStats.records([]) == RunRecords(longest: nil, fastest1k: nil, fastest5k: nil))
}
