import AVFoundation
import ImageIO
import KosuMedia
import Testing

private let frames: [CGImage] = (0..<42).map { index in
    let context = CGContext(
        data: nil, width: 120, height: 120, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.setFillColor(CGColor(red: 0.1, green: 0.1, blue: 0.2, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 120, height: 120))
    context.setFillColor(CGColor(red: 0.3, green: 0.9, blue: 0.6, alpha: 1))
    context.fill(CGRect(x: index * 2, y: 40, width: 30, height: 30))
    return context.makeImage()!
}

private func temporaryFile(_ type: String) -> URL {
    FileManager.default.temporaryDirectory.appending(path: "\(UUID()).\(type)")
}

@Test func gifKeepsFramesAndLoopsForever() throws {
    let file = temporaryFile("gif")
    defer { try? FileManager.default.removeItem(at: file) }
    try GIFEncoder.write(frames, frameDelay: 0.08, to: file)

    let source = try #require(CGImageSourceCreateWithURL(file as CFURL, nil))
    #expect(CGImageSourceGetCount(source) == 42)
    let whole = try #require(CGImageSourceCopyProperties(source, nil) as? [CFString: Any])
    #expect((whole[kCGImagePropertyGIFDictionary] as? [CFString: Any])?[kCGImagePropertyGIFLoopCount] as? Int == 0)
    let frame = try #require(CGImageSourceCopyPropertiesAtIndex(source, 5, nil) as? [CFString: Any])
    let delay = (frame[kCGImagePropertyGIFDictionary] as? [CFString: Any])?[kCGImagePropertyGIFDelayTime] as? Double
    #expect(abs(try #require(delay) - 0.08) < 0.001)
}

@Test func videoRepeatsTheFrames() async throws {
    let file = temporaryFile("mp4")
    defer { try? FileManager.default.removeItem(at: file) }
    // An older file at the same place is replaced.
    try Data("old".utf8).write(to: file)
    try await VideoEncoder.write(frames, frameDelay: 0.08, loops: 3, to: file)

    let video = AVURLAsset(url: file)
    #expect(abs(try await video.load(.duration).seconds - 10.08) < 0.1)
    let track = try #require(try await video.loadTracks(withMediaType: .video).first)
    #expect(try await track.load(.naturalSize) == CGSize(width: 120, height: 120))
}

@Test func noFramesIsAnError() async {
    #expect(throws: MediaError.self) { try GIFEncoder.write([], frameDelay: 0.08, to: temporaryFile("gif")) }
    await #expect(throws: MediaError.self) {
        try await VideoEncoder.write([], frameDelay: 0.08, loops: 1, to: temporaryFile("mp4"))
    }
}
