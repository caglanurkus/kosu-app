import Foundation
import KosuCore
import KosuStore
import SwiftData
import Testing

private let start = Date(timeIntervalSince1970: 1_798_000_000)

private func summary(startedAt: Date = start, meters: Double = 1_000) -> RunSummary {
    RunSummary(
        id: UUID(), startedAt: startedAt, duration: 300, distanceMeters: meters, isEstimated: false,
        points: [TrackPoint(latitude: 41, longitude: 29, altitude: 40, horizontalAccuracy: 5, timestamp: startedAt, segment: 0)]
    )
}

struct RunDraftStoreTests {
    private let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID())/draft.json")
    private var store: RunDraftStore { RunDraftStore(fileURL: file) }

    @Test func draftRoundTrip() throws {
        #expect(store.load() == nil)
        let draft = RunDraft(tracker: RunTracker(startedAt: start), savedAt: start.addingTimeInterval(10))
        try store.save(draft)
        #expect(store.load() == draft)
        store.clear()
        #expect(store.load() == nil)
    }

    @Test func corruptDraftIsIgnored() throws {
        try store.save(RunDraft(tracker: RunTracker(startedAt: start), savedAt: start))
        try Data("{broken".utf8).write(to: file)
        #expect(store.load() == nil)
    }

    @Test func recoveredRunEndsAtLastSave() throws {
        try store.save(RunDraft(tracker: RunTracker(startedAt: start), savedAt: start.addingTimeInterval(12 * 60)))
        let recovered = try #require(store.load())
        #expect(recovered.finish(pedometerMeters: 2_000).duration == 12 * 60)
    }
}

@MainActor
struct RunStoreTests {
    private let store: RunStore

    init() throws {
        let container = try ModelContainer(for: StoredRun.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = RunStore(container: container)
    }

    @Test func savesListsAndDeletes() throws {
        let older = summary()
        let newer = summary(startedAt: start.addingTimeInterval(86_400), meters: 2_000)
        try store.save(older)
        try store.save(newer)
        #expect(try store.all() == [newer, older])
        try store.delete(id: newer.id)
        #expect(try store.all() == [older])
    }

    @Test func savingTwiceKeepsOneRun() throws {
        let run = summary()
        try store.save(run)
        try store.save(run)
        #expect(try store.all() == [run])
    }
}
