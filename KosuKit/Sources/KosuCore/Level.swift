/// The character's level. Going from level n to n + 1 takes 10,000 × n steps.
public struct Level: Equatable, Sendable {
    public let number: Int
    public let stepsIntoLevel: Int
    public let stepsForNext: Int

    public init(totalSteps: Int) {
        var number = 1
        var remaining = max(0, totalSteps)
        while remaining >= number * 10_000 {
            remaining -= number * 10_000
            number += 1
        }
        self.number = number
        self.stepsIntoLevel = remaining
        self.stepsForNext = number * 10_000
    }

    /// The character's look: 1 at the start, 2 from level 5, 3 from level 10.
    public var stage: Int {
        switch number {
        case ..<5: 1
        case ..<10: 2
        default: 3
        }
    }
}
