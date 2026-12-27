import Foundation

/// Anything that can say how many steps were taken in a period.
public protocol StepSource: Sendable {
    func steps(from: Date, to: Date) async throws -> Int
}
