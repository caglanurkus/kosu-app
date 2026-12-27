import Foundation

/// One kilometer of a run, or the shorter piece left at the end.
public struct Split: Equatable, Sendable {
    /// 1 for the first kilometer.
    public let kilometer: Int
    public let meters: Double
    public let duration: TimeInterval

    public init(kilometer: Int, meters: Double, duration: TimeInterval) {
        self.kilometer = kilometer
        self.meters = meters
        self.duration = duration
    }

    public var paceSecondsPerKm: Double { duration / (meters / 1_000) }
}

/// Numbers worked out from finished runs. Runs with an estimated distance have
/// no splits and set no records, but they do count toward the weekly total.
public enum RunStats {
    /// A pace over fewer meters than this says nothing.
    private static let shortestSplit = 10.0

    /// The time each kilometer took, without pauses.
    public static func splits(_ run: RunSummary) -> [Split] {
        let progress = Progress(run)
        var splits: [Split] = []
        var start = 0.0
        while progress.totalMeters - start >= shortestSplit {
            let end = min(start + 1_000, progress.totalMeters)
            splits.append(Split(
                kilometer: splits.count + 1,
                meters: end - start,
                duration: progress.time(at: end) - progress.time(at: start)
            ))
            start = end
        }
        return splits
    }

    /// The least time any stretch of this length took, or nil if the run is shorter or estimated.
    public static func fastest(meters: Double, in run: RunSummary) -> TimeInterval? {
        let progress = Progress(run)
        guard meters > 0, progress.totalMeters >= meters else { return nil }
        // Speed is constant between two points, so the fastest stretch starts or ends at one.
        let starts = progress.samples.flatMap { [$0.meters, $0.meters - meters] }
        return starts
            .filter { $0 >= 0 && $0 <= progress.totalMeters - meters }
            .map { progress.time(at: $0 + meters) - progress.time(at: $0) }
            .min()
    }

    /// The longest run with a measured distance.
    public static func longest(_ runs: [RunSummary]) -> RunSummary? {
        runs.filter { !$0.isEstimated }.max { $0.distanceMeters < $1.distanceMeters }
    }

    /// Meters per week, oldest first. Weeks start on Monday. Weeks without a run
    /// between the first and the last one are included with 0.
    public static func weeklyMeters(_ runs: [RunSummary], calendar: Calendar) -> [(weekStart: DayKey, meters: Double)] {
        var meters: [DayKey: Double] = [:]
        for run in runs {
            meters[monday(before: run.startedAt, calendar: calendar), default: 0] += run.distanceMeters
        }
        guard var week = meters.keys.min(), let last = meters.keys.max() else { return [] }
        var weeks: [(weekStart: DayKey, meters: Double)] = []
        while week <= last {
            weeks.append((week, meters[week] ?? 0))
            week = week.adding(days: 7, calendar: calendar)
        }
        return weeks
    }

    /// The Monday of the week `date` is in, whatever day the phone's calendar starts on.
    private static func monday(before date: Date, calendar: Calendar) -> DayKey {
        let daysSinceMonday = (calendar.component(.weekday, from: date) + 5) % 7
        return DayKey(date, calendar: calendar).adding(days: -daysSinceMonday, calendar: calendar)
    }
}

/// How far the runner was after how much running time. Gaps between segments are left out.
private struct Progress {
    private(set) var samples: [(meters: Double, seconds: TimeInterval)] = [(0, 0)]

    var totalMeters: Double { samples[samples.count - 1].meters }

    init(_ run: RunSummary) {
        guard !run.isEstimated else { return }
        for (previous, point) in zip(run.points, run.points.dropFirst()) where previous.segment == point.segment {
            let last = samples[samples.count - 1]
            let move = previous.distance(to: point)
            guard move > 0 else { continue }
            samples.append((last.meters + move, last.seconds + point.timestamp.timeIntervalSince(previous.timestamp)))
        }
    }

    /// Running time at a distance between 0 and `totalMeters`.
    func time(at meters: Double) -> TimeInterval {
        // Binary search for the first sample at or past this distance.
        var low = 0
        var high = samples.count - 1
        while low < high {
            let middle = (low + high) / 2
            if samples[middle].meters < meters { low = middle + 1 } else { high = middle }
        }
        guard low > 0 else { return 0 }
        let before = samples[low - 1]
        let after = samples[low]
        let share = (meters - before.meters) / (after.meters - before.meters)
        return before.seconds + share * (after.seconds - before.seconds)
    }
}
