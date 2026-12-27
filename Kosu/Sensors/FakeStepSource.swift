#if targetEnvironment(simulator)
import Foundation

/// The simulator has no step counter. Launch arguments choose what it reports:
/// `-fakeSteps 9000` for the number of steps per day, `-fakeDenied YES` for no permission.
final class FakeStepSource: MotionSource {
    let isDenied = UserDefaults.standard.bool(forKey: "fakeDenied")
    private let steps = UserDefaults.standard.object(forKey: "fakeSteps") == nil
        ? 6_240
        : UserDefaults.standard.integer(forKey: "fakeSteps")

    func steps(from: Date, to: Date) async throws -> Int { steps }

    func meters(from: Date, to: Date) async throws -> Double? { to.timeIntervalSince(from) * 3.5 }

    func liveSteps(from start: Date) -> AsyncStream<Int> {
        AsyncStream { $0.finish() }
    }
}
#endif
