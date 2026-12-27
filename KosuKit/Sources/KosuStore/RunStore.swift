import Foundation
import KosuCore
import SwiftData

@Model
public final class StoredRun {
    @Attribute(.unique) public private(set) var id: UUID
    public private(set) var startedAt: Date
    public private(set) var duration: TimeInterval
    public private(set) var distanceMeters: Double
    public private(set) var isEstimated: Bool
    @Attribute(.externalStorage) private var route: Data

    init(_ run: RunSummary) throws {
        id = run.id
        startedAt = run.startedAt
        duration = run.duration
        distanceMeters = run.distanceMeters
        isEstimated = run.isEstimated
        route = try JSONEncoder().encode(run.points)
    }

    func summary() throws -> RunSummary {
        RunSummary(
            id: id, startedAt: startedAt, duration: duration, distanceMeters: distanceMeters,
            isEstimated: isEstimated, points: try JSONDecoder().decode([TrackPoint].self, from: route)
        )
    }
}

/// Finished runs.
@MainActor
public final class RunStore {
    /// Held on purpose: a context stops working once its container is gone.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public init(container: ModelContainer) {
        self.container = container
    }

    public func save(_ run: RunSummary) throws {
        context.insert(try StoredRun(run))
        try context.save()
    }

    /// All runs, newest first.
    public func all() throws -> [RunSummary] {
        try context.fetch(FetchDescriptor<StoredRun>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
            .map { try $0.summary() }
    }

    public func delete(id: UUID) throws {
        try context.delete(model: StoredRun.self, where: #Predicate { $0.id == id })
        try context.save()
    }
}
