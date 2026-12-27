import Foundation
import Testing
@testable import KosuCore

@Test func aNewItemIsWornOnlyWhenItsPlaceIsFree() {
    var wardrobe = Wardrobe()
    wardrobe.award(.firstRun)
    wardrobe.award(.run10k)
    #expect(wardrobe.worn == [.neck: .firstRun])
    wardrobe.toggle(.run10k)
    #expect(wardrobe.worn == [.neck: .run10k])
    wardrobe.toggle(.run10k)
    #expect(wardrobe.worn.isEmpty)
}

@Test func badgesWithoutItemsChangeNothing() {
    var wardrobe = Wardrobe()
    wardrobe.award(.run1k)
    wardrobe.toggle(.marathon)
    wardrobe.toggle(.total10k)
    #expect(wardrobe.worn == [.head: .marathon])
}

@Test func wardrobeSurvivesSaving() throws {
    var wardrobe = Wardrobe()
    [Badge.firstRun, .streak7, .steps20k, .run5k].forEach { wardrobe.award($0) }
    #expect(try JSONDecoder().decode(Wardrobe.self, from: JSONEncoder().encode(wardrobe)) == wardrobe)
}
