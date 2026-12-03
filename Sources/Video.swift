import SwiftUI
import AVFoundation
import AppKit

enum VideoMaker {
  static func even(_ v: CGFloat) -> Int { Int((v / 2).rounded()) * 2 }

  static func buffer(from cg: CGImage, width: Int, height: Int) -> CVPixelBuffer? {
    var pb: CVPixelBuffer?
    let attrs: [String: Any] = [kCVPixelBufferCGImageCompatibilityKey as String: true, kCVPixelBufferCGBitmapContextCompatibilityKey as String: true]
    CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32ARGB, attrs as CFDictionary, &pb)
    guard let buf = pb else { return nil }
    CVPixelBufferLockBaseAddress(buf, [])
    defer { CVPixelBufferUnlockBaseAddress(buf, []) }
    guard let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buf), width: width, height: height, bitsPerComponent: 8,
                              bytesPerRow: CVPixelBufferGetBytesPerRow(buf), space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) else { return nil }
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
    return buf
  }

  // Renders the Studio canvas frame by frame into an MP4 (no screen-recording permission needed).
  // The count animates from the start to today's real count.
  @MainActor
  static func make(model m: Model, seconds: Int, progress: (Double) -> Void) async throws -> URL {
    let r: CGFloat = m.ratio
    let w: Int = r < 1 ? 1080 : even(1080 * r)
    let h: Int = r < 1 ? even(1080 / r) : 1080
    let fps = 24
    let frames = seconds * fps
    let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Movies/AllahDhikr")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = m.videoURL
    try? FileManager.default.removeItem(at: url)

    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let settings: [String: Any] = [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h]
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32ARGB),
      kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? NSError(domain: "video", code: 1) }
    writer.startSession(atSourceTime: .zero)

    let target: Int = m.reverse ? m.revLeft : m.today
    let start: Int = m.reverse ? m.goal : 0
    for i in 0..<frames {
      let p: Double = min(Double(i) / (Double(frames) * 0.8), 1.0)
      let eased: Double = 1.0 - pow(1.0 - p, 3.0)
      let cur: Int = start + Int(Double(target - start) * eased)
      let prog: Double = m.reverse ? Double(m.goal - cur) / Double(m.goal) : min(Double(cur) / Double(m.goal), 1.0)
      let canvas = CanvasView(size: CGSize(width: w, height: h), live: false, time: Double(i) / Double(fps),
                              shownOverride: cur, progressOverride: prog, bumpOverride: p < 1 && i % 8 < 2)
      let renderer = ImageRenderer(content: canvas.environmentObject(m))
      renderer.scale = 1
      guard let cg = renderer.cgImage, let buf = buffer(from: cg, width: w, height: h) else {
        throw NSError(domain: "video", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not render frame \(i)"])
      }
      while !input.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 5_000_000) }
      adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(fps)))
      progress(Double(i) / Double(frames))
      await Task.yield()
    }
    input.markAsFinished()
    await writer.finishWriting()
    if writer.status != .completed { throw writer.error ?? NSError(domain: "video", code: 3) }
    return url
  }
}
