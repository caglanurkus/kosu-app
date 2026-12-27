import Foundation
import KosuCore
import Testing

private let start = Date(timeIntervalSince1970: 1_798_000_000)
private let metersPerDegree = 6_371_000 * Double.pi / 180

/// A run going north from Istanbul. Positions are meters from the start.
private final class Run {
    var tracker = RunTracker(startedAt: start)

    @discardableResult
    func fix(_ north: Double, at seconds: TimeInterval, accuracy: Double = 5) -> Bool {
        tracker.add(
            latitude: 41 + north / metersPerDegree, longitude: 29, altitude: 40,
            accuracy: accuracy, at: start.addingTimeInterval(seconds)
        )
    }

    func pause(at seconds: TimeInterval) { tracker.pause(at: start.addingTimeInterval(seconds)) }
    func resume(at seconds: TimeInterval) { tracker.resume(at: start.addingTimeInterval(seconds)) }
    func finish(at seconds: TimeInterval, pedometer: Double? = nil) -> RunSummary {
        tracker.finish(at: start.addingTimeInterval(seconds), pedometerMeters: pedometer)
    }
}

@Test func straightLine() throws {
    let run = Run()
    for step in 0...100 { run.fix(Double(step) * 10, at: Double(step) * 3) }
    let summary = run.finish(at: 300)
    #expect(abs(summary.distanceMeters - 1_000) < 10)
    #expect(summary.duration == 300)
    #expect(!summary.isEstimated)
    #expect(abs(try #require(summary.paceSecondsPerKm) - 300) < 3)
}

@Test func rejectsInaccuratePoint() {
    let run = Run()
    #expect(!run.fix(0, at: 1, accuracy: 31))
    #expect(!run.fix(0, at: 2, accuracy: -1))
    #expect(run.fix(0, at: 3, accuracy: 30))
}

@Test func rejectsJump() {
    let run = Run()
    run.fix(0, at: 1)
    #expect(!run.fix(50, at: 2))
    #expect(run.tracker.distanceMeters == 0)
}

@Test func rejectsJumpAfterStandingStill() {
    let run = Run()
    for second in 0...120 { run.fix(0, at: Double(second)) }
    #expect(!run.fix(400, at: 121))
    #expect(run.tracker.distanceMeters == 0)
}

@Test func rejectsPointsBeforeStart() {
    let run = Run()
    #expect(!run.fix(0, at: -5))
    #expect(run.fix(0, at: 0))
}

@Test func rejectsRepeatedAndOlderFixes() {
    let run = Run()
    run.fix(0, at: 10)
    #expect(!run.fix(20, at: 10))
    #expect(!run.fix(20, at: 5))
}

@Test func standingStillAddsNothing() {
    let run = Run()
    for second in 0...120 { run.fix([0, 2, -2, 1][second % 4], at: Double(second)) }
    #expect(run.tracker.distanceMeters == 0)
}

@Test func slowWalkIsStillCounted() {
    let run = Run()
    for second in 0...300 { run.fix(Double(second), at: Double(second)) }
    #expect(abs(run.tracker.distanceMeters - 300) < 6)
}

@Test func pauseBreaksSegment() {
    let run = Run()
    for step in 0...10 { run.fix(Double(step) * 10, at: Double(step) * 5) }
    run.pause(at: 60)
    #expect(!run.fix(200, at: 100))
    run.resume(at: 360)
    for step in 0...10 { run.fix(600 + Double(step) * 10, at: 360 + Double(step) * 5) }
    let summary = run.finish(at: 420)
    #expect(abs(summary.distanceMeters - 200) < 2)
    #expect(summary.duration == 120)
    #expect(Set(summary.points.map(\.segment)) == [0, 1])
}

@Test func finishingWhilePausedStopsAtThePause() {
    let run = Run()
    run.pause(at: 100)
    #expect(run.finish(at: 500).duration == 100)
}

@Test func repeatedPauseAndResumeChangeNothing() {
    let run = Run()
    run.pause(at: 10)
    run.pause(at: 20)
    run.resume(at: 30)
    run.resume(at: 40)
    #expect(run.finish(at: 50).duration == 30)
}

@Test func noGpsUsesPedometer() {
    let summary = Run().finish(at: 600, pedometer: 1_200)
    #expect(summary.distanceMeters == 1_200)
    #expect(summary.isEstimated)
    #expect(summary.points.isEmpty)
}

@Test func noGpsAndNoPedometerHasNoPace() {
    let summary = Run().finish(at: 600)
    #expect(summary.distanceMeters == 0)
    #expect(summary.paceSecondsPerKm == nil)
}

@Test(arguments: [(199.0, 120.0, false), (500, 59, false), (200, 60, true)])
func saveableLimits(meters: Double, seconds: TimeInterval, expected: Bool) {
    #expect(Run().finish(at: seconds, pedometer: meters).isSaveable == expected)
}

@Test func trackerSurvivesSavingAndLoading() throws {
    let run = Run()
    for step in 0...10 { run.fix(Double(step) * 10, at: Double(step) * 5) }
    run.pause(at: 60)
    let copy = try JSONDecoder().decode(RunTracker.self, from: JSONEncoder().encode(run.tracker))
    let end = start.addingTimeInterval(500)
    #expect(copy.finish(at: end, pedometerMeters: nil) == run.finish(at: 500))
}

@Test func activePeriodsLeaveOutPauses() {
    let run = Run()
    run.pause(at: 60)
    run.resume(at: 100)
    let periods = run.tracker.activePeriods(at: start.addingTimeInterval(150))
    #expect(periods == [
        DateInterval(start: start, duration: 60),
        DateInterval(start: start.addingTimeInterval(100), duration: 50),
    ])
}

@Test func clockSetBackDoesNotCrash() {
    let run = Run()
    run.pause(at: -30)
    run.resume(at: -20)
    #expect(run.finish(at: -100).duration == 0)
}
