import Foundation

/// Where an item sits on the character.
public enum ItemSlot: String, CaseIterable, Codable, Sendable {
    case head, eyes, neck, back
}

/// Something earned once and never taken back. Listed in the order they are shown.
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
        case .run1k: "İlk kilometre"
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

    /// What to do for it.
    public var requirement: String {
        switch self {
        case .firstRun: "Bir koşu kaydet"
        case .run1k: "Tek koşuda 1 km koş"
        case .run5k: "Tek koşuda 5 km koş"
        case .run10k: "Tek koşuda 10 km koş"
        case .halfMarathon: "Tek koşuda 21,1 km koş"
        case .marathon: "Tek koşuda 42,2 km koş"
        case .total10k: "Bütün koşularında 10 km'ye ulaş"
        case .total50k: "Bütün koşularında 50 km'ye ulaş"
        case .total100k: "Bütün koşularında 100 km'ye ulaş"
        case .total250k: "Bütün koşularında 250 km'ye ulaş"
        case .total500k: "Bütün koşularında 500 km'ye ulaş"
        case .total1000k: "Bütün koşularında 1.000 km'ye ulaş"
        case .streak7: "7 gün üst üste hedefini tuttur"
        case .streak30: "30 gün üst üste hedefini tuttur"
        case .earlyBird: "04.00 ile 07.00 arasında koşuya başla"
        case .steps20k: "Bir günde 20.000 adım at"
        }
    }

    /// The character's item that comes with it. Some badges have none.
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

    /// Every badge these days and runs are enough for.
    public static func earned(days: [DayRecord], runs: [RunSummary], calendar: Calendar) -> Set<Badge> {
        let counted = days.filter(\.countsForBadges)
        let longestRun = runs.map(\.distanceMeters).max() ?? 0
        let total = runs.reduce(0) { $0 + $1.distanceMeters }
        let streak = longestStreak(counted, calendar: calendar)

        return Set(allCases.filter { badge in
            switch badge {
            case .firstRun: !runs.isEmpty
            case .run1k: longestRun >= 1_000
            case .run5k: longestRun >= 5_000
            case .run10k: longestRun >= 10_000
            case .halfMarathon: longestRun >= 21_097.5
            case .marathon: longestRun >= 42_195
            case .total10k: total >= 10_000
            case .total50k: total >= 50_000
            case .total100k: total >= 100_000
            case .total250k: total >= 250_000
            case .total500k: total >= 500_000
            case .total1000k: total >= 1_000_000
            case .streak7: streak >= 7
            case .streak30: streak >= 30
            case .earlyBird: runs.contains { (4..<7).contains(calendar.component(.hour, from: $0.startedAt)) }
            case .steps20k: counted.contains { $0.steps >= 20_000 }
            }
        })
    }

    /// The most days in a row with the goal met, at any time. A day that is still going on cannot break it.
    private static func longestStreak(_ days: [DayRecord], calendar: Calendar) -> Int {
        var longest = 0, current = 0
        var previous: DayKey?
        for day in days.filter(\.goalMet).map(\.day).sorted() {
            current = previous?.adding(days: 1, calendar: calendar) == day ? current + 1 : 1
            longest = max(longest, current)
            previous = day
        }
        return longest
    }
}
