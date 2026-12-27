import Foundation

/// A place the runner passed.
public struct TrackPoint: Codable, Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let altitude: Double
    public let horizontalAccuracy: Double
    public let timestamp: Date
    /// Goes up by one after each pause. Points in different segments are not connected.
    public let segment: Int

    public init(latitude: Double, longitude: Double, altitude: Double, horizontalAccuracy: Double, timestamp: Date, segment: Int) {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.horizontalAccuracy = horizontalAccuracy
        self.timestamp = timestamp
        self.segment = segment
    }

    /// Distance along the earth's surface in meters (haversine).
    public func distance(to other: TrackPoint) -> Double {
        let radians = Double.pi / 180
        let latitudeChange = (other.latitude - latitude) * radians
        let longitudeChange = (other.longitude - longitude) * radians
        let a = pow(sin(latitudeChange / 2), 2)
            + cos(latitude * radians) * cos(other.latitude * radians) * pow(sin(longitudeChange / 2), 2)
        return 2 * 6_371_000 * asin(min(1, sqrt(a)))
    }
}
