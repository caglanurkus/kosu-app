import XCTest
@testable import KosuCore

final class LevelTests: XCTestCase {
    func testStartsAtLevelOne() {
        let level = Level(totalSteps: 0)
        XCTAssertEqual(level.number, 1)
        XCTAssertEqual(level.stepsIntoLevel, 0)
        XCTAssertEqual(level.stepsRemaining, 10_000)
        XCTAssertEqual(level.progress, 0)
    }

    func testLevelChangesExactlyAtThreshold() {
        // (seviye, o seviyeye ulaşmak için gereken toplam adım)
        let thresholds = [(2, 10_000), (3, 30_000), (4, 60_000), (5, 100_000), (10, 450_000)]
        for (number, total) in thresholds {
            XCTAssertEqual(Level(totalSteps: total - 1).number, number - 1, "\(total - 1) adım")
            XCTAssertEqual(Level(totalSteps: total).number, number, "\(total) adım")
        }
    }

    func testProgressInsideLevel() {
        // Seviye 2: 10.000'de başlar, 20.000 adım sürer.
        let level = Level(totalSteps: 15_000)
        XCTAssertEqual(level.number, 2)
        XCTAssertEqual(level.stepsIntoLevel, 5_000)
        XCTAssertEqual(level.stepsToAdvance, 20_000)
        XCTAssertEqual(level.stepsRemaining, 15_000)
        XCTAssertEqual(level.progress, 0.25)
    }

    /// Tasarımdaki tahmin: günde 8.000 adımla seviye 5 ~13 günde, seviye 10 ~8 haftada.
    func testPaceMatchesDesign() {
        XCTAssertEqual(Level(totalSteps: 12 * 8_000).number, 4)
        XCTAssertEqual(Level(totalSteps: 13 * 8_000).number, 5)
        XCTAssertEqual(Level(totalSteps: 56 * 8_000).number, 9)
        XCTAssertEqual(Level(totalSteps: 57 * 8_000).number, 10)
    }

    func testNegativeTotalCountsAsZero() {
        XCTAssertEqual(Level(totalSteps: -500), Level(totalSteps: 0))
    }
}
