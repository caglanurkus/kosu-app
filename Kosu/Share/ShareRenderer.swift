import KosuCore
import KosuMedia
import SwiftUI

/// Makes the files that are shared.
@MainActor
enum ShareRenderer {
    struct Files {
        let gif: URL
        let video: URL
    }

    private static let folder = URL.temporaryDirectory.appending(path: "Share")
    private static let gifSide = 480
    private static let videoSide = 720
    /// The animation is short, so the video plays it more than once.
    private static let videoLoops = 3

    static func makeFiles(for run: RunSummary, stage: Int, worn: [ItemSlot: Badge]) async throws -> Files {
        try? FileManager.default.removeItem(at: folder)
        // A new folder each time, so a screen that was just closed cannot write into these files.
        let place = folder.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        let files = Files(gif: place.appending(path: "kosu.gif"), video: place.appending(path: "kosu.mp4"))

        let small = try await frames(for: run, stage: stage, worn: worn, side: gifSide)
        try await Task.detached { try GIFEncoder.write(small, frameDelay: ShareCardView.frameDelay, to: files.gif) }.value
        let large = try await frames(for: run, stage: stage, worn: worn, side: videoSide)
        try await VideoEncoder.write(large, frameDelay: ShareCardView.frameDelay, loops: videoLoops, to: files.video)
        return files
    }

    private static func frames(for run: RunSummary, stage: Int, worn: [ItemSlot: Badge], side: Int) async throws -> [CGImage] {
        let shape = RouteShape(points: run.points)
        var images: [CGImage] = []
        for frame in 0..<ShareCardView.frameCount {
            try Task.checkCancellation()
            let renderer = ImageRenderer(content: ShareCardView(run: run, shape: shape, stage: stage, worn: worn, frame: frame))
            renderer.scale = Double(side) / ShareCardView.side
            renderer.isOpaque = true
            guard let image = renderer.cgImage else { throw MediaError.cannotWrite }
            images.append(image)
            // Lets the screen keep moving between frames.
            await Task.yield()
        }
        return images
    }
}
