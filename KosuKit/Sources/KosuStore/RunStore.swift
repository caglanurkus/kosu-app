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

    /// The run with its route still encoded, so decoding can happen away from the main thread.
    var encoded: EncodedRun {
        EncodedRun(
            id: id, startedAt: startedAt, duration: duration, distanceMeters: distanceMeters,
            isEstimated: isEstimated, route: route
        )
    }
}

struct EncodedRun: Sendable {
    let id: UUID
    let startedAt: Date
    let duration: TimeInterval
    let distanceMeters: Double
    let isEstimated: Bool
    let route: Data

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
    public func all() async throws -> [RunSummary] {
        let stored = try context.fetch(FetchDescriptor<StoredRun>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
            .map(\.encoded)
        return try await Task.detached { try stored.map { try $0.summary() } }.value
    }

    /// All runs with empty routes. Quick, for sums over the whole history.
    public func withoutRoutes() throws -> [RunSummary] {
        try context.fetch(FetchDescriptor<StoredRun>()).map {
            RunSummary(
                id: $0.id, startedAt: $0.startedAt, duration: $0.duration, distanceMeters: $0.distanceMeters,
                isEstimated: $0.isEstimated, points: []
            )
        }
    }

    public func latest() throws -> RunSummary? {
        var newest = FetchDescriptor<StoredRun>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        newest.fetchLimit = 1
        return try context.fetch(newest).first?.encoded.summary()
    }

    public func delete(id: UUID) throws {
        try context.delete(model: StoredRun.self, where: #Predicate { $0.id == id })
        try context.save()
    }
}
