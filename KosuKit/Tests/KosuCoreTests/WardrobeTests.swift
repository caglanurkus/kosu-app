import Foundation
import KosuCore
import Testing

@Test func newItemOnlyFillsFreeSlot() {
    var wardrobe = Wardrobe()
    wardrobe.award(.firstRun)
    wardrobe.award(.run10k)
    wardrobe.award(.streak7)
    #expect(wardrobe.worn == [.neck: .firstRun, .eyes: .streak7])
}

@Test func toggleSwapsAndTakesOff() {
    var wardrobe = Wardrobe()
    wardrobe.award(.firstRun)
    wardrobe.toggle(.run10k)
    #expect(wardrobe.worn == [.neck: .run10k])
    wardrobe.toggle(.run10k)
    #expect(wardrobe.worn.isEmpty)
}

@Test func badgeWithoutItemChangesNothing() {
    var wardrobe = Wardrobe()
    wardrobe.award(.firstRun)
    wardrobe.award(.run1k)
    wardrobe.toggle(.halfMarathon)
    #expect(wardrobe.worn == [.neck: .firstRun])
}

@Test func wardrobeSurvivesSaving() throws {
    var wardrobe = Wardrobe()
    wardrobe.award(.firstRun)
    wardrobe.award(.total100k)
    let data = try JSONEncoder().encode(wardrobe)
    #expect(try JSONDecoder().decode(Wardrobe.self, from: data) == wardrobe)
}
