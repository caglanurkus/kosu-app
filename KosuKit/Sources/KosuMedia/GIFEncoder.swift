import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Writes frames as an animated GIF that repeats forever.
public enum GIFEncoder {
    public enum Failure: Error { case noFrames, couldNotWrite }

    /// `frameDelay` is in seconds. GIF stores it in hundredths of a second.
    public static func write(_ frames: [CGImage], frameDelay: Double, to url: URL) throws {
        guard !frames.isEmpty else { throw Failure.noFrames }
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.gif.identifier as CFString, frames.count, nil
        ) else { throw Failure.couldNotWrite }

        let file = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]]
        CGImageDestinationSetProperties(destination, file as CFDictionary)
        let frame = [kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFDelayTime: frameDelay,
            kCGImagePropertyGIFUnclampedDelayTime: frameDelay,
        ]]
        for image in frames {
            CGImageDestinationAddImage(destination, image, frame as CFDictionary)
        }
        guard CGImageDestinationFinalize(destination) else { throw Failure.couldNotWrite }
    }
}
