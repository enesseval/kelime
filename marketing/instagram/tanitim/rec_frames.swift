// Ekran kaydından kırpılmış kareler: swift rec_frames.swift <video> <outdir> <plan.json>
// plan.json: [[srcSaniye, y0, y1], ...] (her eleman bir çıkış karesi; genişlik 1000 px)
import AVFoundation
import AppKit
let a = CommandLine.arguments
let asset = AVAsset(url: URL(fileURLWithPath: a[1]))
let out = a[2]; try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
let plan = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: a[3]))) as! [[Double]]
let gen = AVAssetImageGenerator(asset: asset); gen.appliesPreferredTrackTransform = true
gen.requestedTimeToleranceBefore = .zero; gen.requestedTimeToleranceAfter = .zero
var cache: [Int: CGImage] = [:]
for (i, p) in plan.enumerated() {
  let key = Int(p[0] * 600)
  let cg: CGImage
  if let c = cache[key] { cg = c } else { cg = try! gen.copyCGImage(at: CMTime(value: CMTimeValue(key), timescale: 600), actualTime: nil); cache = [key: cg] }
  let y0 = p[1], y1 = p[2], W = 1000.0, s = W / Double(cg.width), H = (y1 - y0) * s
  guard let crop = cg.cropping(to: CGRect(x: 0, y: y0, width: Double(cg.width), height: y1 - y0)) else { continue }
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  NSImage(cgImage: crop, size: .zero).draw(in: NSRect(x: 0, y: 0, width: W, height: H))
  NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: URL(fileURLWithPath: out + String(format: "/%05d.jpg", i)))
}
print("\(plan.count) kare")
