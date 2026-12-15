// swift probe.swift <video> [t1 t2 ... --out dir]  -> süre, boyut, ses akışı; verilen saniyelerde kare (jpg, 360 px) çıkarır
import AVFoundation
import AppKit
let a = CommandLine.arguments
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
let v = asset.tracks(withMediaType: .video).first, au = asset.tracks(withMediaType: .audio)
let sz = v.map { $0.naturalSize.applying($0.preferredTransform) } ?? .zero
print(String(format: "süre %.2f sn  boyut %.0fx%.0f  fps %.1f  ses %d", CMTimeGetSeconds(asset.duration), abs(sz.width), abs(sz.height), v?.nominalFrameRate ?? 0, au.count))
if let i = a.firstIndex(of: "--out") {
  let ts = a[2..<i].compactMap { Double($0) }, out = a[i+1]
  try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
  let g = AVAssetImageGenerator(asset: asset); g.appliesPreferredTrackTransform = true
  g.requestedTimeToleranceBefore = .zero; g.requestedTimeToleranceAfter = .zero
  for t in ts { if let cg = try? g.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil) {
    let r = NSBitmapImageRep(cgImage: cg); try? r.representation(using: .jpeg, properties: [.compressionFactor: 0.85])!.write(to: URL(fileURLWithPath: String(format: "%@/t%06.2f.jpg", out, t))) } }
}
