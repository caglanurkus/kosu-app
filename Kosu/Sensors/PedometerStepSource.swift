import CoreMotion
import Foundation

/// The iPhone's own step counter. It keeps counting while the app is closed.
final class PedometerStepSource: MotionSource {
    struct NoData: Error {}

    var isDenied: Bool {
        switch CMPedometer.authorizationStatus() {
        case .denied, .restricted: true
        default: false
        }
    }

    func steps(from: Date, to: Date) async throws -> Int {
        let pedometer = CMPedometer()
        return try await withCheckedThrowingContinuation { continuation in
            pedometer.queryPedometerData(from: from, to: to) { data, error in
                // Keeps the pedometer alive until it answers.
                _ = pedometer
                if let data {
                    continuation.resume(returning: data.numberOfSteps.intValue)
                } else {
                    continuation.resume(throwing: error ?? NoData())
                }
            }
        }
    }

    func liveSteps(from start: Date) -> AsyncStream<Int> {
        AsyncStream { continuation in
            // Only started here and stopped once when the stream ends.
            nonisolated(unsafe) let pedometer = CMPedometer()
            pedometer.startUpdates(from: start) { data, error in
                if let data {
                    continuation.yield(data.numberOfSteps.intValue)
                } else if error != nil {
                    continuation.finish()
                }
            }
            continuation.onTermination = { _ in pedometer.stopUpdates() }
        }
    }
}
