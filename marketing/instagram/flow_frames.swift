// Flow klibinden kare çıkarır (30 fps, 1080x1920 kırpma): swift flow_frames.swift <klip.mp4> <ep>/flow1_frames [azami_sn]
import AVFoundation
import AppKit
let a = CommandLine.arguments
let asset = AVAsset(url: URL(fileURLWithPath: a[1]))
let out = a[2]; try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
let dur = min(asset.duration.seconds, a.count > 3 ? Double(a[3])! : 99)
let gen = AVAssetImageGenerator(asset: asset); gen.appliesPreferredTrackTransform = true
gen.requestedTimeToleranceBefore = .zero; gen.requestedTimeToleranceAfter = .zero
let n = Int(dur * 30)
for i in 0..<n {
  guard let cg = try? gen.copyCGImage(at: CMTime(seconds: Double(i) / 30, preferredTimescale: 600), actualTime: nil) else { continue }
  let w = Double(cg.width), h = Double(cg.height), s = max(1080 / w, 1920 / h)
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1080, pixelsHigh: 1920, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  NSImage(cgImage: cg, size: .zero).draw(in: NSRect(x: (1080 - w * s) / 2, y: (1920 - h * s) / 2, width: w * s, height: h * s))
  NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!.write(to: URL(fileURLWithPath: out + String(format: "/%05d.jpg", i)))
}
print("\(n) kare")
