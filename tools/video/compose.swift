// A small video editor for the trailers: reads an edit list (JSON) and renders an H.264 .mp4 with sound, using only
// Apple's frameworks. Clips: game footage (a range of Movie Maker PNG frames), still images (key art, logo) with a
// slow zoom, and title cards. Captions use the game's own pixel font (Galmuri). Layouts: "wide" (16:9) and "tall"
// (9:16 shorts: title on top, the game in the middle, a footer). Soundtrack: the game's recorded audio under the game
// clips, plus a music bed looped under everything.
//
//   swiftc -O tools/video/compose.swift -o /tmp/aotn_compose && /tmp/aotn_compose edit.json
import AVFoundation
import AppKit
import CoreText

struct Line: Decodable { let t: String; let size: Double?; let col: String?; let bold: Bool? }
struct Clip: Decodable {
    let kind: String              // game | image | card
    let a: Int?; let b: Int?      // game: frame range [a, b)
    let path: String?             // image
    let dur: Double?              // image / card seconds
    let zoom: [Double]?           // image: start and end scale
    let fit: String?              // image: cover | contain
    let lines: [Line]?            // card / image overlay lines
    let cap: String?              // caption under game footage
    let bg: String?
    let fade: Double?
}
struct Tall: Decodable { let title: String; let sub: String?; let footer: String? }
struct Edit: Decodable {
    let w: Int; let h: Int; let fps: Int; let mbps: Double
    let out: String; let frames: String; let game_wav: String?
    let music: String?; let music_vol: Double?; let game_vol: Double?
    let layout: String?; let fade: Double?; let tall: Tall?; let ext: String?; let hevc: Bool?
    let clips: [Clip]
}

let edit = try JSONDecoder().decode(Edit.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
let W = edit.w, H = edit.h, FPS = edit.fps
let SRC_FPS = 60
let STEP = max(1, SRC_FPS / FPS)    // game frames advanced per output frame
let fontsDir = URL(fileURLWithPath: CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "assets/fonts")
for f in ["Galmuri11.ttf", "Galmuri11-Bold.ttf"] { CTFontManagerRegisterFontsForURL(fontsDir.appendingPathComponent(f) as CFURL, .process, nil) }

func color(_ hex: String, _ a: CGFloat = 1) -> CGColor {
    var s = hex; if s.hasPrefix("#") { s.removeFirst() }
    let v = UInt32(s, radix: 16) ?? 0
    return CGColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
}
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
var imgCache: [String: CGImage] = [:]
func load(_ path: String) -> CGImage? {
    if let c = imgCache[path] { return c }
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
    if !path.contains("/frames/") { imgCache[path] = img }
    return img
}
func frameImage(_ i: Int) -> CGImage? { load(String(format: "%@/f%08d.", edit.frames, i) + (edit.ext ?? "png")) }

/// Draw text centred at (cx, y) — y measured from the top. Pixel font: no antialiasing, a dark outline, a soft shadow.
func text(_ ctx: CGContext, _ s: String, cx: CGFloat, top: CGFloat, size: CGFloat, col: String = "#e8d8b0", bold: Bool = true, maxW: CGFloat? = nil) -> CGFloat {
    let name = bold ? "Galmuri11-Bold" : "Galmuri11"
    var sz = size
    var font = CTFontCreateWithName(name as CFString, sz, nil)
    func make(_ f: CTFont, _ c: CGColor) -> CTLine {
        CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): f, NSAttributedString.Key(kCTForegroundColorAttributeName as String): c]))
    }
    var line = make(font, color(col))
    var wdt = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    if let mw = maxW, wdt > mw { sz = sz * mw / wdt; font = CTFontCreateWithName(name as CFString, sz, nil); line = make(font, color(col)); wdt = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)) }
    let x = cx - wdt / 2, y = CGFloat(H) - top - sz
    ctx.saveGState(); ctx.setShouldAntialias(false); ctx.setAllowsFontSmoothing(false)
    let o = max(2, (sz / 16).rounded())
    let shadow = make(font, color("#0a0710", 0.95))
    for dx in stride(from: -o, through: o, by: o) { for dy in stride(from: -o, through: o, by: o) where dx != 0 || dy != 0 {
        ctx.textPosition = CGPoint(x: x + dx, y: y + dy); CTLineDraw(shadow, ctx) } }
    ctx.textPosition = CGPoint(x: x + o, y: y - o * 2); CTLineDraw(make(font, color("#000000", 0.5)), ctx)
    ctx.textPosition = CGPoint(x: x, y: y); CTLineDraw(line, ctx)
    ctx.restoreGState()
    return sz * 1.35
}

/// Draw an image into rect r: cover (fill and crop) or contain (fit inside), scaled by z about its centre.
func drawImage(_ ctx: CGContext, _ img: CGImage, _ r: CGRect, cover: Bool, z: CGFloat = 1, smooth: Bool = true) {
    let iw = CGFloat(img.width), ih = CGFloat(img.height)
    let s = (cover ? max(r.width / iw, r.height / ih) : min(r.width / iw, r.height / ih)) * z
    let dw = iw * s, dh = ih * s
    ctx.saveGState(); ctx.clip(to: r)
    ctx.interpolationQuality = smooth ? .high : .none
    ctx.draw(img, in: CGRect(x: r.midX - dw / 2, y: r.midY - dh / 2, width: dw, height: dh))
    ctx.restoreGState()
}

// ---------------------------------------------------------------- timeline
struct Seg { let clip: Clip; let start: Int; let len: Int }
var segs: [Seg] = []
var total = 0
for c in edit.clips {
    let n = c.kind == "game" ? (c.b! - c.a!) / STEP : Int(((c.dur ?? 2.5) * Double(FPS)).rounded())
    segs.append(Seg(clip: c, start: total, len: n)); total += n
}
print("timeline: \(segs.count) clips, \(String(format: "%.1f", Double(total) / Double(FPS))) s")

let outURL = URL(fileURLWithPath: edit.out)
let tmpVideo = outURL.deletingLastPathComponent().appendingPathComponent(".compose_video.mp4")
try? FileManager.default.removeItem(at: tmpVideo); try? FileManager.default.removeItem(at: outURL)
let writer = try AVAssetWriter(outputURL: tmpVideo, fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: (edit.hevc ?? false) ? AVVideoCodecType.hevc : AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: (edit.hevc ?? false) ? [AVVideoAverageBitRateKey: Int(edit.mbps * 1_000_000), AVVideoMaxKeyFrameIntervalKey: FPS * 4] as [String: Any] :
        [AVVideoAverageBitRateKey: Int(edit.mbps * 1_000_000), AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: FPS * 2] as [String: Any]])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)

let tall = edit.layout == "tall"
let defFade = edit.fade ?? 0.35
var frameNo = 0
for seg in segs {
    let c = seg.clip
    let fadeN = Double((c.fade ?? defFade) * Double(FPS))
    for k in 0..<seg.len {
        autoreleasepool {
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            let buf = pb!
            CVPixelBufferLockBaseAddress(buf, [])
            let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buf), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buf),
                                space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
            let full = CGRect(x: 0, y: 0, width: W, height: H)
            ctx.setFillColor(color(c.bg ?? "#0b0912")); ctx.fill(full)
            let u = seg.len > 1 ? CGFloat(k) / CGFloat(seg.len - 1) : 0
            switch c.kind {
            case "game":
                if let img = frameImage(c.a! + k * STEP) {
                    if tall {
                        // the game as a square window in the middle of the tall frame, over a blurred copy of itself
                        let gh = CGFloat(W)
                        let gr = CGRect(x: 0, y: (CGFloat(H) - gh) / 2 - 40, width: CGFloat(W), height: gh)
                        ctx.saveGState(); ctx.setAlpha(0.28); drawImage(ctx, img, full, cover: true, z: 1.15); ctx.restoreGState()
                        ctx.setFillColor(color("#0b0912", 0.55)); ctx.fill(full)
                        drawImage(ctx, img, gr, cover: true)
                        ctx.setStrokeColor(color("#c8a050")); ctx.setLineWidth(4); ctx.stroke(gr.insetBy(dx: 2, dy: 2))
                    } else {
                        drawImage(ctx, img, full, cover: true)
                    }
                }
                if let cap = c.cap {
                    if tall { _ = text(ctx, cap, cx: CGFloat(W) / 2, top: CGFloat(H) / 2 + CGFloat(W) / 2 + 10, size: 55, col: "#f0e2bc", maxW: CGFloat(W) - 80) }
                    else {
                        // lower-third caption on a soft band
                        let band = CGRect(x: 0, y: 40, width: CGFloat(W), height: 120)
                        ctx.saveGState()
                        let g = CGGradient(colorsSpace: cs, colors: [color("#000000", 0), color("#000000", 0.55), color("#000000", 0)] as CFArray, locations: [0, 0.5, 1])!
                        ctx.clip(to: band); ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: band.midY), end: CGPoint(x: CGFloat(W), y: band.midY), options: [])
                        ctx.restoreGState()
                        _ = text(ctx, cap, cx: CGFloat(W) / 2, top: CGFloat(H) - 145, size: 44, col: "#f0e2bc", maxW: CGFloat(W) - 160)
                    }
                }
            case "image":
                if let p = c.path, let img = load(p) {
                    let z0 = c.zoom?.first ?? 1, z1 = c.zoom?.last ?? 1.06
                    let z = CGFloat(z0 + (z1 - z0) * Double(u))
                    if tall && c.fit == "still" {
                        let gh = CGFloat(W)
                        let gr = CGRect(x: 0, y: (CGFloat(H) - gh) / 2 - 40, width: CGFloat(W), height: gh)
                        ctx.saveGState(); ctx.setAlpha(0.28); drawImage(ctx, img, full, cover: true, z: 1.15); ctx.restoreGState()
                        ctx.setFillColor(color("#0b0912", 0.55)); ctx.fill(full)
                        drawImage(ctx, img, gr, cover: true, z: z)
                        ctx.setStrokeColor(color("#c8a050")); ctx.setLineWidth(4); ctx.stroke(gr.insetBy(dx: 2, dy: 2))
                        if let cap = c.cap { _ = text(ctx, cap, cx: CGFloat(W) / 2, top: CGFloat(H) / 2 + CGFloat(W) / 2 + 10, size: 55, col: "#f0e2bc", maxW: CGFloat(W) - 80) }
                    } else if c.fit == "still" {
                        drawImage(ctx, img, full, cover: true, z: z)
                        if let cap = c.cap {
                            let band = CGRect(x: 0, y: 40, width: CGFloat(W), height: 120)
                            ctx.saveGState()
                            let g = CGGradient(colorsSpace: cs, colors: [color("#000000", 0), color("#000000", 0.55), color("#000000", 0)] as CFArray, locations: [0, 0.5, 1])!
                            ctx.clip(to: band); ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: band.midY), end: CGPoint(x: CGFloat(W), y: band.midY), options: [])
                            ctx.restoreGState()
                            _ = text(ctx, cap, cx: CGFloat(W) / 2, top: CGFloat(H) - 145, size: 44, col: "#f0e2bc", maxW: CGFloat(W) - 160)
                        }
                    } else if c.fit == "contain" {
                        let side = min(CGFloat(W), CGFloat(H)) * 0.62
                        drawImage(ctx, img, CGRect(x: CGFloat(W) / 2 - side / 2, y: CGFloat(H) / 2 - side / 2 + (tall ? 120 : 30), width: side, height: side), cover: false, z: z)
                    } else { drawImage(ctx, img, full, cover: true, z: z) }
                }
                fallthrough
            case "card":
                if let ls = c.lines, !ls.isEmpty {
                    let heights = ls.map { CGFloat($0.size ?? 44) * 1.35 }
                    var top = (CGFloat(H) - heights.reduce(0, +)) / 2 + (c.kind == "image" && c.fit == "contain" ? CGFloat(H) * (tall ? 0.22 : 0.33) : 0)
                    for l in ls { top += text(ctx, l.t, cx: CGFloat(W) / 2, top: top, size: CGFloat(l.size ?? 44), col: l.col ?? "#e8d8b0", bold: l.bold ?? true, maxW: CGFloat(W) - 100) }
                }
            default: break
            }
            if tall, let t = edit.tall, c.kind == "game" || c.fit == "still" {
                var top: CGFloat = 150
                top += text(ctx, t.title, cx: CGFloat(W) / 2, top: top, size: 99, col: "#e8c878")
                if let s = t.sub { _ = text(ctx, s, cx: CGFloat(W) / 2, top: top, size: 44, col: "#b8ad98", bold: false) }
                if let f = t.footer { _ = text(ctx, f, cx: CGFloat(W) / 2, top: CGFloat(H) - 230, size: 55, col: "#e8c878") }
            }
            // dip to black at the edges of every clip
            var dark: Double = 0
            if fadeN > 0 { dark = max(dark, 1 - Double(k) / fadeN, 1 - Double(seg.len - 1 - k) / fadeN) }
            if dark > 0 { ctx.setFillColor(color("#000000", CGFloat(min(1, dark)))); ctx.fill(full) }
            CVPixelBufferUnlockBaseAddress(buf, [])
            adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(frameNo), timescale: CMTimeScale(FPS)))
            frameNo += 1
            if frameNo % 600 == 0 { print("  \(frameNo)/\(total)") }
        }
    }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
guard writer.status == .completed else { print("video failed: \(String(describing: writer.error))"); exit(1) }

// ---------------------------------------------------------------- sound
func tracks(_ a: AVAsset, _ t: AVMediaType) -> [AVAssetTrack] {
    var r: [AVAssetTrack] = []; let s = DispatchSemaphore(value: 0)
    a.loadTracks(withMediaType: t) { x, _ in r = x ?? []; s.signal() }; s.wait(); return r
}
var vtrackFmt: CMFormatDescription? = nil
func vtracks0FormatHint() -> CMFormatDescription? { vtrackFmt }
let comp = AVMutableComposition()
let dur = CMTime(value: CMTimeValue(total), timescale: CMTimeScale(FPS))
let vt = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
let srcV = tracks(AVURLAsset(url: tmpVideo), .video)[0]
try vt.insertTimeRange(CMTimeRange(start: .zero, duration: dur), of: srcV, at: .zero)
do { let sem4 = DispatchSemaphore(value: 0); srcV.loadValuesAsynchronously(forKeys: ["formatDescriptions"]) { sem4.signal() }; sem4.wait()
     vtrackFmt = (srcV.formatDescriptions.first as! CMFormatDescription) }
var params: [AVMutableAudioMixInputParameters] = []
if let gw = edit.game_wav, let ga = tracks(AVURLAsset(url: URL(fileURLWithPath: gw)), .audio).first {
    let gt = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let p = AVMutableAudioMixInputParameters(track: gt)
    let gv = Float(edit.game_vol ?? 0.8)
    for s in segs where s.clip.kind == "game" {
        let src = CMTimeRange(start: CMTime(value: CMTimeValue(s.clip.a!), timescale: CMTimeScale(SRC_FPS)), duration: CMTime(value: CMTimeValue(s.len), timescale: CMTimeScale(FPS)))
        let at = CMTime(value: CMTimeValue(s.start), timescale: CMTimeScale(FPS))
        try? gt.insertTimeRange(src, of: ga, at: at)
        let f = CMTime(value: CMTimeValue(min(s.len / 4, FPS / 3)), timescale: CMTimeScale(FPS))
        p.setVolumeRamp(fromStartVolume: 0, toEndVolume: gv, timeRange: CMTimeRange(start: at, duration: f))
        p.setVolumeRamp(fromStartVolume: gv, toEndVolume: 0, timeRange: CMTimeRange(start: at + src.duration - f, duration: f))
    }
    params.append(p)
}
if let mp = edit.music, let ma = tracks(AVURLAsset(url: URL(fileURLWithPath: mp)), .audio).first {
    let mt = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let mlen = ma.timeRange.duration
    var t = CMTime.zero
    while t < dur {
        let left = dur - t
        try? mt.insertTimeRange(CMTimeRange(start: .zero, duration: min(mlen, left)), of: ma, at: t)
        t = t + mlen
    }
    let p = AVMutableAudioMixInputParameters(track: mt)
    let mv = Float(edit.music_vol ?? 0.5)
    let two = CMTime(seconds: 2, preferredTimescale: 600)
    p.setVolumeRamp(fromStartVolume: 0, toEndVolume: mv, timeRange: CMTimeRange(start: .zero, duration: two))
    p.setVolumeRamp(fromStartVolume: mv, toEndVolume: 0, timeRange: CMTimeRange(start: dur - CMTime(seconds: 3, preferredTimescale: 600), duration: CMTime(seconds: 3, preferredTimescale: 600)))
    params.append(p)
}
let mix = AVMutableAudioMix(); mix.inputParameters = params
// mux: the video as encoded (no second encode), the mixed sound as AAC
let reader = try AVAssetReader(asset: comp)
let vOut = AVAssetReaderTrackOutput(track: vt, outputSettings: nil)
reader.add(vOut)
let aTracks = comp.tracks(withMediaType: .audio)
var aOut: AVAssetReaderAudioMixOutput? = nil
if !aTracks.isEmpty {
    let o = AVAssetReaderAudioMixOutput(audioTracks: aTracks, audioSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2,
        AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
    o.audioMix = mix; reader.add(o); aOut = o
}
let w2 = try AVAssetWriter(outputURL: outURL, fileType: .mp4)
let srcFmt = vtracks0FormatHint()
let vIn = AVAssetWriterInput(mediaType: .video, outputSettings: nil, sourceFormatHint: srcFmt)
w2.add(vIn)
var aIn: AVAssetWriterInput? = nil
if aOut != nil {
    let i = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 128000])
    w2.add(i); aIn = i
}
reader.startReading(); w2.startWriting(); w2.startSession(atSourceTime: .zero)
let group = DispatchGroup()
func pump(_ input: AVAssetWriterInput, _ output: AVAssetReaderOutput, _ q: String) {
    group.enter()
    input.requestMediaDataWhenReady(on: DispatchQueue(label: q)) {
        while input.isReadyForMoreMediaData {
            if let sb = output.copyNextSampleBuffer() { input.append(sb) } else { input.markAsFinished(); group.leave(); return }
        }
    }
}
pump(vIn, vOut, "v")
if let i = aIn, let o = aOut { pump(i, o, "a") }
group.wait()
let s3 = DispatchSemaphore(value: 0); w2.finishWriting { s3.signal() }; s3.wait()
guard w2.status == .completed else { print("mux failed: \(String(describing: w2.error)) \(String(describing: reader.error))"); exit(1) }
try? FileManager.default.removeItem(at: tmpVideo)
print("wrote \(outURL.path)")
