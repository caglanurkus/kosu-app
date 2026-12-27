/// One day's steps, with the goal that was set on that day.
public struct DayRecord: Equatable, Sendable {
    public let day: DayKey
    public let steps: Int
    public let goal: Int
    /// False for days before the app was installed.
    public let countsForBadges: Bool

    public init(day: DayKey, steps: Int, goal: Int, countsForBadges: Bool) {
        self.day = day
        self.steps = steps
        self.goal = goal
        self.countsForBadges = countsForBadges
    }

    public var goalMet: Bool { steps >= goal }
}
