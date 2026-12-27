import Foundation
import KosuCore
import Testing

private let istanbul: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return calendar
}()

private let firstDay = DayKey(year: 2026, month: 12, day: 28)

/// One record per step count, on consecutive days. A nil leaves that day out.
private func days(_ steps: [Int?], counts: Bool = true) -> [DayRecord] {
    steps.enumerated().compactMap { index, steps in
        steps.map {
            DayRecord(day: firstDay.adding(days: index, calendar: istanbul), steps: $0, goal: 8_000, countsForBadges: counts)
        }
    }
}

private func run(_ meters: Double, hour: Int = 12, minute: Int = 0) -> RunSummary {
    let start = istanbul.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: hour, minute: minute))!
    return RunSummary(id: UUID(), startedAt: start, duration: 1_800, distanceMeters: meters, isEstimated: false, points: [])
}

private func earned(_ days: [DayRecord] = [], runs: [RunSummary] = []) -> Set<Badge> {
    Badge.earned(days: days, runs: runs, calendar: istanbul)
}

@Test func nothingEarnedAtStart() {
    #expect(earned().isEmpty)
}

@Test(arguments: [
    (Badge.run1k, 999.0, 1_000.0),
    (.run5k, 4_999, 5_000),
    (.run10k, 9_999, 10_000),
    (.halfMarathon, 21_097, 21_098),
    (.marathon, 42_194, 42_195),
])
func singleRunBadges(badge: Badge, below: Double, enough: Double) {
    #expect(!earned(runs: [run(below)]).contains(badge))
    #expect(earned(runs: [run(enough)]).contains(badge))
    // Two runs do not add up to a single long one.
    #expect(!earned(runs: [run(below), run(below)]).contains(badge))
}

@Test func longRunEarnsShorterBadges() {
    #expect(earned(runs: [run(10_000)]) == [.firstRun, .run1k, .run5k, .run10k, .total10k])
}

@Test(arguments: [
    (Badge.total10k, 10_000.0), (.total50k, 50_000), (.total100k, 100_000),
    (.total250k, 250_000), (.total500k, 500_000), (.total1000k, 1_000_000),
])
func totalDistanceBadges(badge: Badge, total: Double) {
    #expect(!earned(runs: [run(total / 2), run(total / 2 - 1)]).contains(badge))
    #expect(earned(runs: [run(total / 2), run(total / 2)]).contains(badge))
}

@Test func streakNeedsConsecutiveDays() {
    let met = 8_000
    #expect(!earned(days(Array(repeating: met, count: 6))).contains(.streak7))
    #expect(earned(days(Array(repeating: met, count: 7))).contains(.streak7))
    // Six days, then a day under the goal or without a record, then one more.
    #expect(!earned(days([met, met, met, met, met, met, 7_999, met])).contains(.streak7))
    #expect(!earned(days([met, met, met, met, met, met, nil, met])).contains(.streak7))
}

@Test func longStreak() {
    #expect(!earned(days(Array(repeating: 8_000, count: 29))).contains(.streak30))
    #expect(earned(days(Array(repeating: 8_000, count: 30))) == [.streak7, .streak30])
}

@Test func unfinishedTodayKeepsStreak() {
    #expect(earned(days(Array(repeating: 8_000, count: 7) + [500])).contains(.streak7))
}

@Test func streakIgnoresRecordOrder() {
    #expect(earned(days(Array(repeating: 8_000, count: 7)).reversed()).contains(.streak7))
}

@Test func daysBeforeInstallDoNotCount() {
    #expect(earned(days(Array(repeating: 20_000, count: 7), counts: false)).isEmpty)
    let mixed = days(Array(repeating: 8_000, count: 7)).enumerated().map { index, day in
        DayRecord(day: day.day, steps: day.steps, goal: day.goal, countsForBadges: index > 0)
    }
    #expect(!earned(mixed).contains(.streak7))
}

@Test func twentyThousandStepsInOneDay() {
    #expect(!earned(days([19_999, 19_999])).contains(.steps20k))
    #expect(earned(days([20_000])).contains(.steps20k))
}

@Test func earlyBirdStartsBetweenFourAndSeven() {
    #expect(!earned(runs: [run(500, hour: 3, minute: 59)]).contains(.earlyBird))
    #expect(earned(runs: [run(500, hour: 4)]).contains(.earlyBird))
    #expect(earned(runs: [run(500, hour: 6, minute: 59)]).contains(.earlyBird))
    #expect(!earned(runs: [run(500, hour: 7)]).contains(.earlyBird))
}

@Test func tenBadgesUnlockItems() {
    #expect(Badge.allCases.count == 16)
    #expect(Badge.allCases.filter { $0.item != nil }.count == 10)
}
