import Foundation

/// One kilometer of a run. The last one can be shorter.
public struct Split: Equatable, Sendable {
    public let kilometer: Int
    public let meters: Double
    public let duration: TimeInterval

    public var paceSecondsPerKm: Double { duration / (meters / 1_000) }
}

/// Pace and height at one place of a run, for charts.
public struct ProfilePoint: Equatable, Sendable {
    public let meters: Double
    public let paceSecondsPerKm: Double
    public let altitude: Double
}

public struct RunRecords: Equatable, Sendable {
    public struct Record: Equatable, Sendable {
        public let runID: UUID
        /// Meters for the longest run, seconds for the fastest ones.
        public let value: Double
    }

    public let longest: Record?
    public let fastest1k: Record?
    public let fastest5k: Record?
}

/// Numbers worked out from finished runs. Runs with an estimated distance have no details and set no records.
public enum RunStats {
    /// A shorter rest than this gets no split of its own.
    private static let shortestSplit = 10.0

    public static func splits(_ run: RunSummary) -> [Split] {
        guard let line = RunTimeline(run) else { return [] }
        return stride(from: 0, to: line.totalMeters, by: 1_000).enumerated().compactMap { index, from in
            let to = min(from + 1_000, line.totalMeters)
            guard to - from >= shortestSplit else { return nil }
            return Split(kilometer: index + 1, meters: to - from, duration: line.seconds(at: to) - line.seconds(at: from))
        }
    }

    /// The shortest time for this distance anywhere in the run, or nil when the run is shorter.
    public static func fastest(meters: Double, in run: RunSummary) -> TimeInterval? {
        guard let line = RunTimeline(run), line.totalMeters >= meters else { return nil }
        // The best stretch always starts or ends at a recorded point.
        var best = TimeInterval.infinity
        for mark in line.marks {
            if mark.meters + meters <= line.totalMeters {
                best = min(best, line.seconds(at: mark.meters + meters) - mark.seconds)
            }
            if mark.meters >= meters {
                best = min(best, mark.seconds - line.seconds(at: mark.meters - meters))
            }
        }
        return best
    }

    /// Up to about 100 evenly spaced points, each averaged over the 200 meters around it.
    public static func profile(_ run: RunSummary) -> [ProfilePoint] {
        guard let line = RunTimeline(run) else { return [] }
        let count = min(100, max(2, Int(line.totalMeters / 25)))
        return (0...count).map { index in
            let meters = line.totalMeters * Double(index) / Double(count)
            let from = max(0, meters - 100), to = min(line.totalMeters, meters + 100)
            let heights = stride(from: from, through: to, by: 20).map(line.altitude)
            return ProfilePoint(
                meters: meters,
                paceSecondsPerKm: (line.seconds(at: to) - line.seconds(at: from)) / ((to - from) / 1_000),
                altitude: heights.reduce(0, +) / Double(heights.count)
            )
        }
    }

    /// Total distance of each week that has a run, oldest first. Weeks start on Monday.
    public static func weeklyMeters(_ runs: [RunSummary], calendar: Calendar) -> [(weekStart: DayKey, meters: Double)] {
        Dictionary(grouping: runs) { weekStart(of: $0.startedAt, calendar: calendar) }
            .map { (weekStart: $0.key, meters: $0.value.reduce(0) { $0 + $1.distanceMeters }) }
            .sorted { $0.weekStart < $1.weekStart }
    }

    public static func weekStart(of date: Date, calendar: Calendar) -> DayKey {
        let daysSinceMonday = (calendar.component(.weekday, from: date) + 5) % 7
        return DayKey(date, calendar: calendar).adding(days: -daysSinceMonday, calendar: calendar)
    }

    public static func records(_ runs: [RunSummary]) -> RunRecords {
        let measured = runs.filter { !$0.isEstimated }
        func fastest(_ meters: Double) -> RunRecords.Record? {
            measured
                .compactMap { run in Self.fastest(meters: meters, in: run).map { .init(runID: run.id, value: $0) } }
                .min { $0.value < $1.value }
        }
        return RunRecords(
            longest: measured.max { $0.distanceMeters < $1.distanceMeters }.map { .init(runID: $0.id, value: $0.distanceMeters) },
            fastest1k: fastest(1_000),
            fastest5k: fastest(5_000)
        )
    }
}

/// A route as distance against running time. Pauses take no time and no distance.
private struct RunTimeline {
    struct Mark {
        let meters: Double
        let seconds: TimeInterval
        let altitude: Double
    }

    let marks: [Mark]
    var totalMeters: Double { marks.last!.meters }

    init?(_ run: RunSummary) {
        guard !run.isEstimated, let first = run.points.first else { return nil }
        var marks = [Mark(meters: 0, seconds: 0, altitude: first.altitude)]
        for (from, to) in zip(run.points, run.points.dropFirst()) {
            let last = marks.last!
            let isConnected = from.segment == to.segment
            marks.append(Mark(
                meters: last.meters + (isConnected ? from.distance(to: to) : 0),
                seconds: last.seconds + (isConnected ? to.timestamp.timeIntervalSince(from.timestamp) : 0),
                altitude: to.altitude
            ))
        }
        guard marks.last!.meters > 0 else { return nil }
        self.marks = marks
    }

    func seconds(at meters: Double) -> TimeInterval { value(\.seconds, at: meters) }
    func altitude(at meters: Double) -> Double { value(\.altitude, at: meters) }

    private func value(_ path: KeyPath<Mark, Double>, at meters: Double) -> Double {
        // Binary search for the first mark at or after this distance.
        var low = 0, high = marks.count - 1
        while low < high {
            let middle = (low + high) / 2
            if marks[middle].meters < meters { low = middle + 1 } else { high = middle }
        }
        let after = marks[low]
        guard low > 0, after.meters > meters else { return after[keyPath: path] }
        let before = marks[low - 1]
        let share = (meters - before.meters) / (after.meters - before.meters)
        return before[keyPath: path] + (after[keyPath: path] - before[keyPath: path]) * share
    }
}
