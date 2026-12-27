import Testing
import KosuCore

@Test(arguments: [
    (0, Mood.sleeping), (1_999, .sleeping),
    (2_000, .awake), (3_999, .awake),
    (4_000, .walking), (7_999, .walking),
    (8_000, .dancing), (20_000, .dancing),
])
func moodFollowsSteps(steps: Int, expected: Mood) {
    #expect(Mood.current(steps: steps, goal: 8_000, isRunning: false) == expected)
}

@Test func runningWinsOverSteps() {
    #expect(Mood.current(steps: 0, goal: 8_000, isRunning: true) == .running)
    #expect(Mood.current(steps: 9_000, goal: 8_000, isRunning: true) == .running)
}
