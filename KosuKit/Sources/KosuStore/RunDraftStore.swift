import Foundation
import KosuCore

/// A run in progress, written to disk so it survives the app being closed.
public struct RunDraft: Codable, Equatable, Sendable {
    public let tracker: RunTracker
    public let savedAt: Date

    public init(tracker: RunTracker, savedAt: Date) {
        self.tracker = tracker
        self.savedAt = savedAt
    }

    /// Ends the run at the last save. What happened after that is unknown.
    public func finish(pedometerMeters: Double?) -> RunSummary {
        tracker.finish(at: savedAt, pedometerMeters: pedometerMeters)
    }
}

public struct RunDraftStore: Sendable {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func save(_ draft: RunDraft) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(draft).write(to: fileURL, options: .atomic)
    }

    public func load() -> RunDraft? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(RunDraft.self, from: data)
    }

    public func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
