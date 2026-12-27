import Foundation

/// A place on the character that holds one item at a time.
public enum ItemSlot: String, CaseIterable, Codable, Sendable {
    case head, eyes, neck, back
}

/// Something the user earns once and keeps forever.
public enum Badge: String, CaseIterable, Codable, Sendable {
    case firstRun, run1k, run5k, run10k, halfMarathon, marathon
    case total10k, total50k, total100k, total250k, total500k, total1000k
    case streak7, streak30, earlyBird, steps20k

    public enum Tier: Sendable { case bronze, silver, gold }

    public var tier: Tier {
        switch self {
        case .firstRun, .run1k, .run5k, .total10k, .total50k, .streak7, .earlyBird: .bronze
        case .run10k, .halfMarathon, .total100k, .total250k, .steps20k: .silver
        case .marathon, .total500k, .total1000k, .streak30: .gold
        }
    }

    public var title: String {
        switch self {
        case .firstRun: "İlk koşu"
        case .run1k: "İlk 1 km"
        case .run5k: "5 km"
        case .run10k: "10 km"
        case .halfMarathon: "Yarı maraton"
        case .marathon: "Maraton"
        case .total10k: "Toplam 10 km"
        case .total50k: "Toplam 50 km"
        case .total100k: "Toplam 100 km"
        case .total250k: "Toplam 250 km"
        case .total500k: "Toplam 500 km"
        case .total1000k: "Toplam 1.000 km"
        case .streak7: "7 günlük seri"
        case .streak30: "30 günlük seri"
        case .earlyBird: "Erkenci"
        case .steps20k: "20.000 adım"
        }
    }

    /// How to earn the badge, shown while it is locked.
    public var requirement: String {
        switch self {
        case .firstRun: "İlk koşunu tamamla"
        case .run1k: "Tek koşuda 1 km koş"
        case .run5k: "Tek koşuda 5 km koş"
        case .run10k: "Tek koşuda 10 km koş"
        case .halfMarathon: "Tek koşuda 21,1 km koş"
        case .marathon: "Tek koşuda 42,2 km koş"
        case .total10k: "Koşularda toplam 10 km'ye ulaş"
        case .total50k: "Koşularda toplam 50 km'ye ulaş"
        case .total100k: "Koşularda toplam 100 km'ye ulaş"
        case .total250k: "Koşularda toplam 250 km'ye ulaş"
        case .total500k: "Koşularda toplam 500 km'ye ulaş"
        case .total1000k: "Koşularda toplam 1.000 km'ye ulaş"
        case .streak7: "7 gün üst üste hedefini tamamla"
        case .streak30: "30 gün üst üste hedefini tamamla"
        case .earlyBird: "04.00 ile 07.00 arasında koşuya başla"
        case .steps20k: "Bir günde 20.000 adım at"
        }
    }

    /// The item the badge unlocks, or nil if it has none.
    public var item: (name: String, slot: ItemSlot)? {
        switch self {
        case .firstRun: ("Atkı", .neck)
        case .run5k: ("Koşu bandanası", .head)
        case .run10k: ("Madalya", .neck)
        case .marathon: ("Defne tacı", .head)
        case .total100k: ("Pelerin", .back)
        case .total1000k: ("Altın pelerin", .back)
        case .streak7: ("Güneş gözlüğü", .eyes)
        case .streak30: ("Taç", .head)
        case .earlyBird: ("Horoz şapkası", .head)
        case .steps20k: ("Roket çanta", .back)
        case .run1k, .halfMarathon, .total10k, .total50k, .total250k, .total500k: nil
        }
    }

    /// Every badge these days and runs are enough for. Badges earned earlier are
    /// kept by the caller, so deleting a run never takes one away.
    public static func earned(days: [DayRecord], runs: [RunSummary], calendar: Calendar) -> Set<Badge> {
        let longestRun = runs.map(\.distanceMeters).max() ?? 0
        let totalMeters = runs.reduce(0) { $0 + $1.distanceMeters }
        let countedDays = days.filter(\.countsForBadges)
        let streak = longestStreak(in: countedDays, calendar: calendar)

        return Set(allCases.filter { badge in
            switch badge {
            case .firstRun: !runs.isEmpty
            case .run1k: longestRun >= 1_000
            case .run5k: longestRun >= 5_000
            case .run10k: longestRun >= 10_000
            case .halfMarathon: longestRun >= 21_097.5
            case .marathon: longestRun >= 42_195
            case .total10k: totalMeters >= 10_000
            case .total50k: totalMeters >= 50_000
            case .total100k: totalMeters >= 100_000
            case .total250k: totalMeters >= 250_000
            case .total500k: totalMeters >= 500_000
            case .total1000k: totalMeters >= 1_000_000
            case .streak7: streak >= 7
            case .streak30: streak >= 30
            case .earlyBird: runs.contains { (4..<7).contains(calendar.component(.hour, from: $0.startedAt)) }
            case .steps20k: countedDays.contains { $0.steps >= 20_000 }
            }
        })
    }

    /// The most calendar days in a row with the goal met. A day without a record breaks the streak.
    private static func longestStreak(in days: [DayRecord], calendar: Calendar) -> Int {
        var longest = 0
        var current = 0
        var expected: DayKey?
        for day in days.filter(\.goalMet).map(\.day).sorted() {
            current = day == expected ? current + 1 : 1
            longest = max(longest, current)
            expected = day.adding(days: 1, calendar: calendar)
        }
        return longest
    }
}
