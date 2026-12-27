/// The items the character is wearing, at most one per slot.
public struct Wardrobe: Codable, Equatable, Sendable {
    public private(set) var worn: [ItemSlot: Badge] = [:]

    public init() {}

    /// Puts on a newly earned item if its slot is free.
    public mutating func award(_ badge: Badge) {
        guard let slot = badge.item?.slot, worn[slot] == nil else { return }
        worn[slot] = badge
    }

    /// Takes the item off if it is worn, otherwise puts it on in place of the current one.
    public mutating func toggle(_ badge: Badge) {
        guard let slot = badge.item?.slot else { return }
        worn[slot] = worn[slot] == badge ? nil : badge
    }
}
