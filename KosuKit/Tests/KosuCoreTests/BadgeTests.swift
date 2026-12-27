import Foundation
import Testing
@testable import KosuCore

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    return calendar
}()

private func run(_ meters: Double, hour: Int = 12, minute: Int = 0) -> RunSummary {
    let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: hour, minute: minute))!
    return RunSummary(id: UUID(), startedAt: start, duration: 600, distanceMeters: meters, isEstimated: false, points: [])
}

/// Days in December, by day of the month. The goal is 8,000.
private func day(_ number: Int, steps: Int = 8_000, counts: Bool = true) -> DayRecord {
    DayRecord(day: DayKey(year: 2026, month: 12, day: number), steps: steps, goal: 8_000, countsForBadges: counts)
}

private func earned(days: [DayRecord] = [], runs: [RunSummary] = []) -> Set<Badge> {
    Badge.earned(days: days, runs: runs, calendar: calendar)
}

@Test func nothingDoneNothingEarned() {
    #expect(earned().isEmpty)
}

@Test(arguments: [
    (Badge.run1k, 1_000.0), (.run5k, 5_000), (.run10k, 10_000), (.halfMarathon, 21_098), (.marathon, 42_195),
])
func oneRunIsLongEnough(badge: Badge, meters: Double) {
    #expect(!earned(runs: [run(meters - 1)]).contains(badge))
    #expect(earned(runs: [run(meters)]).contains(badge))
}

@Test func aLongRunEarnsTheShorterBadgesToo() {
    #expect(earned(runs: [run(10_000)]) == [.firstRun, .run1k, .run5k, .run10k, .total10k])
}

@Test(arguments: [
    (Badge.total10k, 10_000.0), (.total50k, 50_000), (.total100k, 100_000),
    (.total250k, 250_000), (.total500k, 500_000), (.total1000k, 1_000_000),
])
func distanceAddsUp(badge: Badge, meters: Double) {
    #expect(!earned(runs: [run(meters / 2), run(meters / 2 - 1)]).contains(badge))
    #expect(earned(runs: [run(meters / 2), run(meters / 2)]).contains(badge))
}

@Test func sevenDaysInARow() {
    #expect(earned(days: (1...7).map { day($0) }).contains(.streak7))
    #expect(!earned(days: (1...6).map { day($0) }).contains(.streak7))
    #expect(earned(days: (1...30).map { day($0) }).contains(.streak30))
    #expect(!earned(days: (1...29).map { day($0) }).contains(.streak30))
}

@Test func aMissedOrMissingDayBreaksTheStreak() {
    let missed = (1...6).map { day($0) } + [day(7, steps: 100), day(8)]
    let missing = (1...6).map { day($0) } + [day(8)]
    #expect(!earned(days: missed).contains(.streak7))
    #expect(!earned(days: missing).contains(.streak7))
}

@Test func anUnfinishedTodayKeepsYesterdaysStreak() {
    #expect(earned(days: (1...7).map { day($0) } + [day(8, steps: 10)]).contains(.streak7))
}

@Test func daysBeforeInstallDoNotCount() {
    #expect(earned(days: (1...7).map { day($0, steps: 25_000, counts: false) }).isEmpty)
    #expect(earned(days: [day(1, steps: 20_000)]) == [.steps20k])
    #expect(earned(days: [day(1, steps: 19_999)]).isEmpty)
}

@Test(arguments: [(3, 59, false), (4, 0, true), (6, 59, true), (7, 0, false)])
func earlyBirdHours(hour: Int, minute: Int, expected: Bool) {
    #expect(earned(runs: [run(500, hour: hour, minute: minute)]).contains(.earlyBird) == expected)
}

@Test func tenBadgesBringAnItem() {
    let items = Badge.allCases.compactMap(\.item)
    #expect(Badge.allCases.count == 16)
    #expect(items.count == 10)
    #expect(Set(items.map(\.name)).count == 10)
}
