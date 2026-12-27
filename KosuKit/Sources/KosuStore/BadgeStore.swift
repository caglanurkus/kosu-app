import Foundation
import KosuCore
import SwiftData

@Model
public final class StoredBadge {
    @Attribute(.unique) public private(set) var name: String
    public private(set) var earnedAt: Date

    init(_ badge: Badge, earnedAt: Date) {
        name = badge.rawValue
        self.earnedAt = earnedAt
    }
}

/// Badges earned so far. They stay, whatever happens to the runs behind them.
@MainActor
public final class BadgeStore {
    /// Held on purpose: a context stops working once its container is gone.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public init(container: ModelContainer) {
        self.container = container
    }

    public func earned() throws -> Set<Badge> {
        Set(try context.fetch(FetchDescriptor<StoredBadge>()).compactMap { Badge(rawValue: $0.name) })
    }

    /// Keeps the badges and returns the ones that were not there before, in their usual order.
    public func award(_ badges: Set<Badge>, at date: Date) throws -> [Badge] {
        let new = badges.subtracting(try earned())
        guard !new.isEmpty else { return [] }
        new.forEach { context.insert(StoredBadge($0, earnedAt: date)) }
        try context.save()
        return Badge.allCases.filter(new.contains)
    }
}
