// Builds an H.264 .mp4 (with the AAC soundtrack) from Godot Movie Maker output: a PNG sequence f00000000.png ...
// and the f.wav written next to it. Uses only Apple's AVFoundation — nothing to install.
//
//   swiftc -O tools/video/encode.swift -o /tmp/aotn_encode
//   /tmp/aotn_encode <frames_dir> <out.mp4> [fps=60] [bitrate_mbps=16] [start_frame=0] [end_frame=-1]
import AVFoundation
import AppKit
import CoreVideo

let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: encode <frames_dir> <out.mp4> [fps] [mbps] [start] [end]"); exit(1) }
let dir = URL(fileURLWithPath: args[1])
let out = URL(fileURLWithPath: args[2])
let fps = Int32(args.count > 3 ? Int(args[3])! : 60)
let mbps = args.count > 4 ? Double(args[4])! : 16
let fm = FileManager.default
var frames = try fm.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".png") }.sorted()
let start = args.count > 5 ? Int(args[5])! : 0
let end = args.count > 6 ? Int(args[6])! : -1
frames = Array(frames[start..<(end < 0 ? frames.count : min(end, frames.count))])
guard let first = NSImage(contentsOf: dir.appendingPathComponent(frames[0])),
      let rep0 = first.representations.first else { print("no frames"); exit(1) }
let W = rep0.pixelsWide, H = rep0.pixelsHigh
print("frames \(frames.count), \(W)x\(H) @ \(fps) fps")

let tmpVideo = out.deletingLastPathComponent().appendingPathComponent(".video_only.mp4")
try? fm.removeItem(at: tmpVideo); try? fm.removeItem(at: out)
let writer = try AVAssetWriter(outputURL: tmpVideo, fileType: .mp4)
let settings: [String: Any] = [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: Int(mbps * 1_000_000), AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                                      AVVideoMaxKeyFrameIntervalKey: Int(fps) * 2],
]
let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
writer.add(input)
writer.startWriting(); writer.startSession(atSourceTime: .zero)
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
for (i, name) in frames.enumerated() {
    autoreleasepool {
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
        guard let src = CGImageSourceCreateWithURL(dir.appendingPathComponent(name) as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
        guard let buf = pb else { return }
        CVPixelBufferLockBaseAddress(buf, [])
        let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buf), width: W, height: H, bitsPerComponent: 8,
                            bytesPerRow: CVPixelBufferGetBytesPerRow(buf), space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
        ctx.interpolationQuality = .none
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
        CVPixelBufferUnlockBaseAddress(buf, [])
        adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: fps))
        if i % 600 == 0 { print("  \(i)/\(frames.count)") }
    }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0)
writer.finishWriting { sem.signal() }; sem.wait()
guard writer.status == .completed else { print("video failed: \(String(describing: writer.error))"); exit(1) }

// mux in the soundtrack (the part matching the chosen frame range)
let wavs = try fm.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".wav") }
let comp = AVMutableComposition()
let vAsset = AVURLAsset(url: tmpVideo)
let dur = CMTime(value: CMTimeValue(frames.count), timescale: fps)
let vt = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
let semL = DispatchSemaphore(value: 0)
var vtracks: [AVAssetTrack] = []
vAsset.loadTracks(withMediaType: .video) { t, _ in vtracks = t ?? []; semL.signal() }; semL.wait()
try vt.insertTimeRange(CMTimeRange(start: .zero, duration: dur), of: vtracks[0], at: .zero)
if let wav = wavs.first {
    let aAsset = AVURLAsset(url: dir.appendingPathComponent(wav))
    var atracks: [AVAssetTrack] = []
    let semA = DispatchSemaphore(value: 0)
    aAsset.loadTracks(withMediaType: .audio) { t, _ in atracks = t ?? []; semA.signal() }; semA.wait()
    if let a = atracks.first {
        let at = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
        let aStart = CMTime(value: CMTimeValue(start), timescale: fps)
        try? at.insertTimeRange(CMTimeRange(start: aStart, duration: dur), of: a, at: .zero)
    }
}
guard let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetPassthrough) else { print("no exporter"); exit(1) }
ex.outputURL = out; ex.outputFileType = .mp4
let semE = DispatchSemaphore(value: 0)
ex.exportAsynchronously { semE.signal() }; semE.wait()
if ex.status != .completed {
    // passthrough can refuse PCM audio: re-encode audio with a preset instead
    try? fm.removeItem(at: out)
    let ex2 = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
    ex2.outputURL = out; ex2.outputFileType = .mp4
    let s2 = DispatchSemaphore(value: 0)
    ex2.exportAsynchronously { s2.signal() }; s2.wait()
    guard ex2.status == .completed else { print("export failed: \(String(describing: ex2.error))"); exit(1) }
}
try? fm.removeItem(at: tmpVideo)
print("wrote \(out.path)")
