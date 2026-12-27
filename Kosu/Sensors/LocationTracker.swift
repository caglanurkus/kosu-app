import CoreLocation

/// GPS during a run. Off at all other times.
@MainActor
final class LocationTracker: NSObject {
    enum Access { case precise, approximate, denied }

    var onFix: ((CLLocation) -> Void)?

    private let manager = CLLocationManager()
    private var waiting: [CheckedContinuation<Void, Never>] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
    }

    var access: Access {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.accuracyAuthorization == .fullAccuracy ? .precise : .approximate
        default: .denied
        }
    }

    /// Shows the system question the first time, then waits for the answer.
    func requestAccess() async -> Access {
        if manager.authorizationStatus == .notDetermined {
            await withCheckedContinuation { continuation in
                waiting.append(continuation)
                manager.requestWhenInUseAuthorization()
            }
        }
        return access
    }

    func start() {
        guard access != .denied else { return }
        // Keeps the run going while the screen is locked.
        manager.allowsBackgroundLocationUpdates = true
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
    }
}

// The manager is created on the main thread, so it also calls back there.
extension LocationTracker: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        MainActor.assumeIsolated { locations.forEach { onFix?($0) } }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // GPS keeps trying by itself. The run screen shows when there is no signal.
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus != .notDetermined else { return }
        MainActor.assumeIsolated {
            waiting.forEach { $0.resume() }
            waiting = []
        }
    }
}
