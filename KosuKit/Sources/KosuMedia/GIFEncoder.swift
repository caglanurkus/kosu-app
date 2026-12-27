import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum MediaError: Error {
    case noFrames
    case cannotWrite
}

public enum GIFEncoder {
    /// Writes an animation that loops forever. `frameDelay` is in seconds.
    public static func write(_ frames: [CGImage], frameDelay: Double, to file: URL) throws {
        guard !frames.isEmpty else { throw MediaError.noFrames }
        guard let gif = CGImageDestinationCreateWithURL(file as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else {
            throw MediaError.cannotWrite
        }
        CGImageDestinationSetProperties(gif, [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
        ] as CFDictionary)
        let timing = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: frameDelay, kCGImagePropertyGIFUnclampedDelayTime: frameDelay,
            ],
        ] as CFDictionary
        for frame in frames { CGImageDestinationAddImage(gif, frame, timing) }
        guard CGImageDestinationFinalize(gif) else { throw MediaError.cannotWrite }
    }
}
