import Foundation

/// Turns GPS fixes into distance and time while a run is going on.
public struct RunTracker: Codable, Equatable, Sendable {
    private static let worstAccuracy = 30.0
    private static let topSpeed = 10.0
    /// GPS wanders a little even when standing still. Shorter moves are ignored.
    private static let shortestMove = 5.0

    public let id: UUID
    public let startedAt: Date
    public private(set) var points: [TrackPoint] = []
    public private(set) var distanceMeters = 0.0
    public var isPaused: Bool { periodStart == nil }

    /// Running time before each pause.
    private var finishedPeriods: [DateInterval] = []
    /// When the current stretch of running began. Nil while paused.
    private var periodStart: Date?
    /// The latest believable fix of this segment, also when it was too close to add.
    private var latestFix: TrackPoint?

    public init(startedAt: Date) {
        id = UUID()
        self.startedAt = startedAt
        periodStart = startedAt
    }

    /// Returns true when the fix became part of the route.
    @discardableResult
    public mutating func add(latitude: Double, longitude: Double, altitude: Double, accuracy: Double, at time: Date) -> Bool {
        guard let periodStart, time >= periodStart, (0...Self.worstAccuracy).contains(accuracy) else { return false }
        let point = TrackPoint(
            latitude: latitude, longitude: longitude, altitude: altitude,
            horizontalAccuracy: accuracy, timestamp: time, segment: finishedPeriods.count
        )

        guard let latestFix, let lastPoint = points.last else {
            points.append(point)
            self.latestFix = point
            return true
        }
        let elapsed = time.timeIntervalSince(latestFix.timestamp)
        guard elapsed > 0, latestFix.distance(to: point) <= Self.topSpeed * elapsed else { return false }
        self.latestFix = point

        let move = lastPoint.distance(to: point)
        guard move >= Self.shortestMove else { return false }
        distanceMeters += move
        points.append(point)
        return true
    }

    public mutating func pause(at time: Date) {
        guard !isPaused else { return }
        finishedPeriods = activePeriods(at: time)
        periodStart = nil
        latestFix = nil
    }

    public mutating func resume(at time: Date) {
        guard isPaused else { return }
        periodStart = time
    }

    /// The stretches of running until `time`, without pauses.
    public func activePeriods(at time: Date) -> [DateInterval] {
        guard let periodStart else { return finishedPeriods }
        return finishedPeriods + [DateInterval(start: periodStart, end: max(periodStart, time))]
    }

    public func activeDuration(at time: Date) -> TimeInterval {
        activePeriods(at: time).reduce(0) { $0 + $1.duration }
    }

    public func finish(at time: Date, pedometerMeters: Double?) -> RunSummary {
        let hasRoute = distanceMeters > 0
        return RunSummary(
            id: id,
            startedAt: startedAt,
            duration: activeDuration(at: time),
            distanceMeters: hasRoute ? distanceMeters : pedometerMeters ?? 0,
            isEstimated: !hasRoute && pedometerMeters != nil,
            points: hasRoute ? points : []
        )
    }
}
