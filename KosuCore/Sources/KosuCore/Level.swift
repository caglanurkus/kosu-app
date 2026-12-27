/// Toplam adımdan hesaplanan karakter seviyesi.
///
/// Seviye 1'den başlar. Seviye n'den n+1'e geçmek 10.000 × n adım ister.
public struct Level: Equatable, Sendable {
    /// Şu anki seviye, en az 1.
    public let number: Int
    /// Bu seviyeye gelindiğinden beri atılan adım.
    public let stepsIntoLevel: Int

    /// Bu seviyeden bir sonrakine geçmek için gereken toplam adım.
    public var stepsToAdvance: Int { Self.stepsToAdvance(from: number) }

    /// Sonraki seviyeye kalan adım.
    public var stepsRemaining: Int { stepsToAdvance - stepsIntoLevel }

    /// Seviye çubuğu için ilerleme: 0 (yeni seviye) ile 1 arası, 1 hariç.
    public var progress: Double { Double(stepsIntoLevel) / Double(stepsToAdvance) }

    /// Negatif toplam 0 sayılır.
    public init(totalSteps: Int) {
        var number = 1
        var remaining = max(0, totalSteps)
        while remaining >= Self.stepsToAdvance(from: number) {
            remaining -= Self.stepsToAdvance(from: number)
            number += 1
        }
        self.number = number
        self.stepsIntoLevel = remaining
    }

    private static func stepsToAdvance(from level: Int) -> Int { 10_000 * level }
}
