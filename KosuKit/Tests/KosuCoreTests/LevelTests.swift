import Testing
import KosuCore

@Test(arguments: [
    (0, 1), (9_999, 1), (10_000, 2), (29_999, 2), (30_000, 3),
    (100_000, 5), (449_999, 9), (450_000, 10),
])
func levelFromTotalSteps(total: Int, expected: Int) {
    #expect(Level(totalSteps: total).number == expected)
}

@Test func progressInsideALevel() {
    let level = Level(totalSteps: 15_000)
    #expect(level.stepsIntoLevel == 5_000)
    #expect(level.stepsForNext == 20_000)
}

@Test(arguments: [(99_999, 1), (100_000, 2), (449_999, 2), (450_000, 3)])
func appearanceChangesAtLevelsFiveAndTen(total: Int, stage: Int) {
    #expect(Level(totalSteps: total).stage == stage)
}
