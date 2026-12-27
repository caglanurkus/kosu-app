import Foundation

/// A finished run.
public struct RunSummary: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let startedAt: Date
    /// Time spent running, without pauses.
    public let duration: TimeInterval
    public let distanceMeters: Double
    /// True when there was no GPS and the distance comes from the step counter.
    public let isEstimated: Bool
    public let points: [TrackPoint]

    public init(id: UUID, startedAt: Date, duration: TimeInterval, distanceMeters: Double, isEstimated: Bool, points: [TrackPoint]) {
        self.id = id
        self.startedAt = startedAt
        self.duration = duration
        self.distanceMeters = distanceMeters
        self.isEstimated = isEstimated
        self.points = points
    }

    public var paceSecondsPerKm: Double? {
        distanceMeters > 0 ? duration / (distanceMeters / 1_000) : nil
    }

    /// Runs under 200 meters or one minute are not kept.
    public var isSaveable: Bool { distanceMeters >= 200 && duration >= 60 }
}
