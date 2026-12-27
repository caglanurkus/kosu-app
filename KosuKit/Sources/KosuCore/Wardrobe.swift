/// The items the character wears, at most one in each place.
public struct Wardrobe: Codable, Equatable, Sendable {
    public private(set) var worn: [ItemSlot: Badge] = [:]

    public init() {}

    /// Puts on a newly earned item, unless something is already there.
    public mutating func award(_ badge: Badge) {
        guard let slot = badge.item?.slot, worn[slot] == nil else { return }
        worn[slot] = badge
    }

    /// Takes the item off, or puts it on in place of what was there.
    public mutating func toggle(_ badge: Badge) {
        guard let slot = badge.item?.slot else { return }
        worn[slot] = worn[slot] == badge ? nil : badge
    }
}
