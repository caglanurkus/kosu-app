import Foundation
import Testing
import KosuCore

private func calendar(_ zone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}

@Test func midnightStartsANewDay() {
    let istanbul = calendar("Europe/Istanbul")
    let midnight = DayKey(year: 2026, month: 12, day: 28).start(in: istanbul)
    #expect(DayKey(midnight.addingTimeInterval(-60), calendar: istanbul) == DayKey(year: 2026, month: 12, day: 27))
    #expect(DayKey(midnight.addingTimeInterval(60), calendar: istanbul) == DayKey(year: 2026, month: 12, day: 28))
}

@Test func addingADayCrossesTheYear() {
    let next = DayKey(year: 2026, month: 12, day: 31).adding(days: 1, calendar: calendar("Europe/Istanbul"))
    #expect(next == DayKey(year: 2027, month: 1, day: 1))
}

@Test func addingADayWorksWhenClocksChange() {
    let warsaw = calendar("Europe/Warsaw")
    // Clocks go forward on 28 March 2027 and back on 31 October 2027.
    #expect(DayKey(year: 2027, month: 3, day: 28).adding(days: 1, calendar: warsaw) == DayKey(year: 2027, month: 3, day: 29))
    #expect(DayKey(year: 2027, month: 10, day: 31).adding(days: 1, calendar: warsaw) == DayKey(year: 2027, month: 11, day: 1))
}

@Test func daysSortByDate() {
    #expect(DayKey(year: 2026, month: 12, day: 31) < DayKey(year: 2027, month: 1, day: 1))
    #expect(DayKey(year: 2026, month: 9, day: 30) < DayKey(year: 2026, month: 10, day: 1))
}

@Test func goalIsMetAtExactlyTheGoal() {
    let day = DayKey(year: 2026, month: 12, day: 27)
    #expect(!DayRecord(day: day, steps: 7_999, goal: 8_000, countsForBadges: true).goalMet)
    #expect(DayRecord(day: day, steps: 8_000, goal: 8_000, countsForBadges: true).goalMet)
}
