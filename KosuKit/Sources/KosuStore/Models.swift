import KosuCore
import SwiftData

@Model
public final class StoredDay {
    #Unique<StoredDay>([\.year, \.month, \.day])

    public private(set) var year: Int
    public private(set) var month: Int
    public private(set) var day: Int
    public var steps: Int
    public var goal: Int
    public private(set) var countsForBadges: Bool

    init(_ record: DayRecord) {
        year = record.day.year
        month = record.day.month
        day = record.day.day
        steps = record.steps
        goal = record.goal
        countsForBadges = record.countsForBadges
    }

    var key: DayKey { DayKey(year: year, month: month, day: day) }

    var record: DayRecord {
        DayRecord(day: key, steps: steps, goal: goal, countsForBadges: countsForBadges)
    }
}
