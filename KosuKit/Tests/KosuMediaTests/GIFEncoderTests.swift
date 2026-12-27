import CoreGraphics
import Foundation
import ImageIO
import KosuMedia
import Testing

private func frame(brightness: Double, size: Int = 48) throws -> CGImage {
    let context = try #require(CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(CGColor(red: brightness, green: 0.4, blue: 0.6, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    return try #require(context.makeImage())
}

private func temporaryFile() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).gif")
}

@Test func gifKeepsFramesDelayAndLoop() throws {
    let url = temporaryFile()
    defer { try? FileManager.default.removeItem(at: url) }
    try GIFEncoder.write((0..<42).map { try frame(brightness: Double($0) / 41) }, frameDelay: 0.08, to: url)

    let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    #expect(CGImageSourceGetCount(source) == 42)
    let file = try #require(CGImageSourceCopyProperties(source, nil) as? [String: Any])
    let fileGIF = try #require(file[kCGImagePropertyGIFDictionary as String] as? [String: Any])
    #expect(fileGIF[kCGImagePropertyGIFLoopCount as String] as? Int == 0)
    for index in 0..<42 {
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any])
        let gif = try #require(properties[kCGImagePropertyGIFDictionary as String] as? [String: Any])
        let delay = try #require(gif[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double)
        #expect(abs(delay - 0.08) < 0.001)
    }
}

@Test func gifNeedsFrames() {
    #expect(throws: GIFEncoder.Failure.noFrames) {
        try GIFEncoder.write([], frameDelay: 0.08, to: temporaryFile())
    }
}

@Test func gifReportsAnUnwritablePlace() throws {
    let url = URL(filePath: "/no-such-folder/run.gif")
    let frames = [try frame(brightness: 1)]
    #expect(throws: GIFEncoder.Failure.couldNotWrite) {
        try GIFEncoder.write(frames, frameDelay: 0.08, to: url)
    }
}
