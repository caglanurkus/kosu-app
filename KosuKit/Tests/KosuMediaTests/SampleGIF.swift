import CoreGraphics
import Foundation
import KosuCore
import KosuMedia
import Testing

/// Not a check: draws a made-up run so the GIF can be looked at.
@Test func writeSampleGIF() throws {
    guard let path = ProcessInfo.processInfo.environment["SAMPLE_GIF"] else { return }
    let points = (0...200).map { index in
        let t = Double(index) / 200 * 2 * .pi
        return TrackPoint(
            latitude: 41 + 0.004 * sin(t) + 0.0012 * sin(3 * t), longitude: 29 + 0.007 * cos(t) + 0.001 * cos(2 * t),
            altitude: 0, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: Double(index)), segment: 0
        )
    }
    let shape = try #require(RouteShape(points: points))
    func place(_ p: CGPoint) -> CGPoint { CGPoint(x: 60 + p.x * 360, y: 420 - p.y * 360) }
    let frames = try (0..<42).map { index in
        let context = try #require(CGContext(
            data: nil, width: 480, height: 480, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 0.09, green: 0.11, blue: 0.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 480, height: 480))
        context.setLineWidth(12)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        func stroke(_ lines: [[CGPoint]], _ color: CGColor) {
            for line in lines { context.addLines(between: line.map(place)) }
            context.setStrokeColor(color)
            context.strokePath()
        }
        let progress = Double(index) / 41
        stroke(shape.segments, CGColor(red: 0.2, green: 0.24, blue: 0.36, alpha: 1))
        stroke(shape.drawn(upTo: progress), CGColor(red: 1, green: 0.55, blue: 0.25, alpha: 1))
        let runner = place(shape.position(at: progress))
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fillEllipse(in: CGRect(x: runner.x - 16, y: runner.y - 16, width: 32, height: 32))
        return try #require(context.makeImage())
    }
    try GIFEncoder.write(frames, frameDelay: 0.08, to: URL(filePath: path))
}
