/// What the character is doing.
public enum Mood: String, Sendable {
    case sleeping, awake, walking, dancing, running

    public static func current(steps: Int, goal: Int, isRunning: Bool) -> Mood {
        if isRunning { return .running }
        if steps >= goal { return .dancing }
        if steps * 2 >= goal { return .walking }
        if steps * 4 >= goal { return .awake }
        return .sleeping
    }
}
