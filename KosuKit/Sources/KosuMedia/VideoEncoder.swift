import AVFoundation
import CoreGraphics

public enum VideoEncoder {
    /// Writes the frames `loops` times in a row as an H.264 video. Width and height must be even.
    public static func write(_ frames: [CGImage], frameDelay: Double, loops: Int, to file: URL) async throws {
        guard let first = frames.first, loops > 0 else { throw MediaError.noFrames }
        try? FileManager.default.removeItem(at: file)

        let writer = try AVAssetWriter(outputURL: file, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: first.width,
            AVVideoHeightKey: first.height,
        ])
        let buffers = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: first.width,
            kCVPixelBufferHeightKey as String: first.height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? MediaError.cannotWrite }
        writer.startSession(atSourceTime: .zero)

        do {
            let total = frames.count * loops
            for index in 0..<total {
                while !input.isReadyForMoreMediaData {
                    guard writer.status == .writing else { throw writer.error ?? MediaError.cannotWrite }
                    try await Task.sleep(for: .milliseconds(5))
                }
                try Task.checkCancellation()
                let buffer = try pixelBuffer(of: frames[index % frames.count], from: buffers.pixelBufferPool)
                guard buffers.append(buffer, withPresentationTime: time(index, frameDelay)) else {
                    throw writer.error ?? MediaError.cannotWrite
                }
            }
            input.markAsFinished()
            writer.endSession(atSourceTime: time(total, frameDelay))
        } catch {
            writer.cancelWriting()
            throw error
        }
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? MediaError.cannotWrite }
    }

    private static func time(_ frame: Int, _ frameDelay: Double) -> CMTime {
        CMTime(seconds: Double(frame) * frameDelay, preferredTimescale: 600)
    }

    private static func pixelBuffer(of image: CGImage, from pool: CVPixelBufferPool?) throws -> CVPixelBuffer {
        var created: CVPixelBuffer?
        guard let pool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &created) == kCVReturnSuccess, let buffer = created else {
            throw MediaError.cannotWrite
        }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer),
            bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { throw MediaError.cannotWrite }
        context.draw(image, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
        return buffer
    }
}
