import Foundation
import KosuStore

/// A step counter the app can show live and check permission for.
protocol MotionSource: StepSource {
    var isDenied: Bool { get }
    /// Total steps since `start`, sent again each time it grows.
    func liveSteps(from start: Date) -> AsyncStream<Int>
}
