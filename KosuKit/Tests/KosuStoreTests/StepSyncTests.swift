import Foundation
import KosuCore
import KosuStore
import SwiftData
import Testing

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return calendar
}()

private func day(_ day: Int) -> DayKey { DayKey(year: 2026, month: 12, day: day) }
private func noon(_ key: DayKey) -> Date { key.start(in: calendar).addingTimeInterval(12 * 3600) }

private actor FakeSource: StepSource {
    struct Unavailable: Error {}
    private(set) var asked: [DayKey] = []
    private(set) var periods: [(from: Date, to: Date)] = []
    private var answer: Int?

    init(_ answer: Int?) { self.answer = answer }
    func set(_ answer: Int?) { self.answer = answer; asked = []; periods = [] }

    func steps(from: Date, to: Date) async throws -> Int {
        asked.append(DayKey(from, calendar: calendar))
        periods.append((from, to))
        guard let answer else { throw Unavailable() }
        return answer
    }
}

@MainActor
struct StepSyncTests {
    private let source = FakeSource(5_000)
    private let sync: StepSync

    init() throws {
        let container = try ModelContainer(for: StoredDay.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        sync = StepSync(container: container, source: source, calendar: calendar)
    }

    @Test func firstSyncReadsTodayAndSixDaysBefore() async throws {
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        let records = try sync.records()
        #expect(records.map(\.day) == (21...27).map(day))
        #expect(records.map(\.countsForBadges) == [false, false, false, false, false, false, true])
        #expect(records.allSatisfy { $0.steps == 5_000 && $0.goal == 8_000 })
        let periods = await source.periods
        #expect(periods.first?.from == day(21).start(in: calendar))
        #expect(periods.first?.to == day(22).start(in: calendar))
        #expect(periods.last?.to == noon(day(27)))
    }

    @Test func laterSyncRefetchesFromLastStoredDay() async throws {
        try await sync.sync(now: noon(day(25)), installDay: day(25), currentGoal: 8_000)
        await source.set(6_000)
        try await sync.sync(now: noon(day(27)), installDay: day(25), currentGoal: 8_000)
        #expect(await source.asked == [day(25), day(26), day(27)])
        let records = try sync.records()
        #expect(records.map(\.day) == (19...27).map(day))
        #expect(records.suffix(3).allSatisfy { $0.steps == 6_000 && $0.countsForBadges })
    }

    @Test func neverLowersStoredSteps() async throws {
        await source.set(9_000)
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        await source.set(4_000)
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        #expect(try sync.records().last?.steps == 9_000)
        #expect(try sync.records().count == 7)
    }

    @Test func goalChangeKeepsPastDays() async throws {
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        try sync.setGoal(10_000, today: day(27))
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 10_000)
        #expect(try sync.records().suffix(2).map(\.goal) == [8_000, 10_000])
    }

    @Test func gapLongerThanSevenDays() async throws {
        try await sync.sync(now: noon(day(10)), installDay: day(10), currentGoal: 8_000)
        await source.set(7_000)
        try await sync.sync(now: noon(day(22)), installDay: day(10), currentGoal: 8_000)
        #expect(await source.asked == (16...22).map(day))
        #expect(try sync.records().map(\.day) == ((4...10).map(day) + (16...22).map(day)))
    }

    @Test func sourceErrorKeepsData() async throws {
        try await sync.sync(now: noon(day(26)), installDay: day(26), currentGoal: 8_000)
        let before = try sync.records()
        await source.set(nil)
        await #expect(throws: FakeSource.Unavailable.self) {
            try await sync.sync(now: noon(day(27)), installDay: day(26), currentGoal: 8_000)
        }
        #expect(try sync.records() == before)
    }

    @Test func overlappingSyncsStoreEachDayOnce() async throws {
        async let first: Void = sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        async let second: Void = sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        _ = try await (first, second)
        #expect(try sync.records().map(\.day) == (21...27).map(day))
    }

    @Test func clockSetBackStillReadsToday() async throws {
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        await source.set(8_500)
        try await sync.sync(now: noon(day(25)), installDay: day(27), currentGoal: 8_000)
        #expect(await source.asked == [day(25)])
    }

    /// The app hands the storage over and keeps no reference of its own.
    @Test func keepsItsStorageAlive() async throws {
        func makeSync() throws -> StepSync {
            let container = try ModelContainer(for: StoredDay.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            return StepSync(container: container, source: source, calendar: calendar)
        }
        let sync = try makeSync()
        try await sync.sync(now: noon(day(27)), installDay: day(27), currentGoal: 8_000)
        #expect(try sync.records().count == 7)
    }
}
