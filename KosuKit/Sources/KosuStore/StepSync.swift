import Foundation
import KosuCore
import SwiftData

/// Copies daily totals from the phone's step counter into the app's own storage.
/// The phone only remembers the last seven days, so older days live here.
@MainActor
public final class StepSync {
    private static let daysKeptByPhone = 7

    /// Held on purpose: a context stops working once its container is gone.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }
    private let source: StepSource
    private let calendar: Calendar

    public init(container: ModelContainer, source: StepSource, calendar: Calendar) {
        self.container = container
        self.source = source
        self.calendar = calendar
    }

    public func sync(now: Date, installDay: DayKey, currentGoal: Int) async throws {
        let today = DayKey(now, calendar: calendar)
        let oldest = today.adding(days: 1 - Self.daysKeptByPhone, calendar: calendar)
        // The last stored day may have been read before it ended, so read it again.
        let lastStored = try storedDays().map(\.key).max() ?? oldest
        var day = min(max(lastStored, oldest), today)

        var fetched: [(day: DayKey, steps: Int)] = []
        while day <= today {
            let next = day.adding(days: 1, calendar: calendar)
            let steps = try await source.steps(from: day.start(in: calendar), to: min(next.start(in: calendar), now))
            fetched.append((day, steps))
            day = next
        }

        // Look up the stored days only now: another sync may have finished during the reads.
        let stored = Dictionary(uniqueKeysWithValues: try storedDays().map { ($0.key, $0) })
        for (day, steps) in fetched {
            if let existing = stored[day] {
                // The phone may have already dropped part of its oldest day.
                existing.steps = max(existing.steps, steps)
            } else {
                context.insert(StoredDay(DayRecord(
                    day: day, steps: steps, goal: currentGoal, countsForBadges: day >= installDay
                )))
            }
        }
        try context.save()
    }

    /// All stored days, oldest first.
    public func records() throws -> [DayRecord] {
        try storedDays().map(\.record).sorted { $0.day < $1.day }
    }

    /// Changes today's goal. Past days keep the goal they had.
    public func setGoal(_ goal: Int, today: DayKey) throws {
        try storedDays().first { $0.key == today }?.goal = goal
        try context.save()
    }

    private func storedDays() throws -> [StoredDay] {
        try context.fetch(FetchDescriptor<StoredDay>())
    }
}
