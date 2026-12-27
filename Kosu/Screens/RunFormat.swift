import Foundation

/// Turkish texts for distances, times and paces.
enum RunFormat {
    private static let locale = Locale(identifier: "tr_TR")

    /// 5,42
    static func kilometers(_ meters: Double) -> String {
        // Rounded down, so 5 km never shows before it is reached.
        let hundredths = (meters / 10).rounded(.down) / 100
        return hundredths.formatted(.number.precision(.fractionLength(2)).locale(locale))
    }

    /// 24:05 or 1:02:09
    static func duration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let (hours, minutes, rest) = (total / 3_600, total / 60 % 60, total % 60)
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, rest)
            : String(format: "%02d:%02d", minutes, rest)
    }

    /// 5:30 per kilometer. A dash when standing or too slow to mean anything.
    static func pace(_ secondsPerKm: Double?) -> String {
        guard let secondsPerKm, secondsPerKm < 3_600 else { return "–:––" }
        let total = Int(secondsPerKm.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
