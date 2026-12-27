import Foundation
import KosuStore

/// A step counter the app can show live and check permission for.
protocol MotionSource: StepSource {
    var isDenied: Bool { get }
    /// Walking and running distance estimated from steps.
    func meters(from: Date, to: Date) async throws -> Double?
    /// Total steps since `start`, sent again each time it grows.
    func liveSteps(from start: Date) -> AsyncStream<Int>
}
