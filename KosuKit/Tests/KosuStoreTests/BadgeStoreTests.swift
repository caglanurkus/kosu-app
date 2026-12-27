import Foundation
import KosuCore
import KosuStore
import SwiftData
import Testing

@MainActor
struct BadgeStoreTests {
    private let badges: BadgeStore
    private let runs: RunStore

    init() throws {
        let container = try ModelContainer(
            for: StoredBadge.self, StoredRun.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        badges = BadgeStore(container: container)
        runs = RunStore(container: container)
    }

    @Test func eachBadgeIsNewOnlyOnce() throws {
        #expect(try badges.award([.run1k, .firstRun], at: .now) == [.firstRun, .run1k])
        #expect(try badges.award([.run1k, .firstRun], at: .now).isEmpty)
        #expect(try badges.award([.run1k, .firstRun, .run5k], at: .now) == [.run5k])
        #expect(try badges.earned() == [.firstRun, .run1k, .run5k])
    }

    @Test func badgesStayWhenTheRunIsDeleted() throws {
        let run = RunSummary(id: UUID(), startedAt: .now, duration: 400, distanceMeters: 1_200, isEstimated: false, points: [])
        try runs.save(run)
        _ = try badges.award(Badge.earned(days: [], runs: runs.withoutRoutes(), calendar: .current), at: .now)
        try runs.delete(id: run.id)
        let now = Badge.earned(days: [], runs: try runs.withoutRoutes(), calendar: .current)
        #expect(now.isEmpty)
        #expect(try badges.award(now, at: .now).isEmpty)
        #expect(try badges.earned().isSuperset(of: [.firstRun, .run1k]))
    }

    @Test func runsWithoutRoutesKeepTheirNumbers() throws {
        let point = TrackPoint(latitude: 52, longitude: 21, altitude: 100, horizontalAccuracy: 5, timestamp: .now, segment: 0)
        let run = RunSummary(id: UUID(), startedAt: .now, duration: 400, distanceMeters: 1_200, isEstimated: false, points: [point])
        try runs.save(run)
        let light = try #require(try runs.withoutRoutes().first)
        #expect(light.id == run.id && light.distanceMeters == 1_200 && light.points.isEmpty)
    }
}
