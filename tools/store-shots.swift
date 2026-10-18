// Composes store images from real in-app screenshots (art direction rule 10: real gameplay, large captions on a
// solid accent band, calm palette). Run: swift tools/store-shots.swift <shots-dir> <prefix>
// Input: <prefix>-<start>-iphone.png / -ipad.png from tools/capture.sh.
// Output: Builds/store/app-store/{iphone,ipad}/NN.png, Builds/store/play/{icon,feature}.png and play/phone/NN.png.
import AppKit
import CoreText
import ImageIO

let args = CommandLine.arguments
guard args.count == 3 else { print("usage: swift tools/store-shots.swift <shots-dir> <prefix>"); exit(2) }
let shotsDir = args[1], prefix = args[2]
let root = FileManager.default.currentDirectoryPath
for f in ["AtkinsonHyperlegible-Bold.ttf"] {
  CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(root)/assets/fonts/\(f)") as CFURL, .process, nil)
}
let accent = NSColor(srgbRed: 0x4F/255, green: 0x7F/255, blue: 0x6A/255, alpha: 1)

// start, caption (first two show what is different: big tiles and the daily board; Apple 4.3)
let shots: [(String, String)] = [
  ("level-2", "Big tiles.\nNo timer."),
  ("home-streak", "A new board\nevery day."),
  ("win", "Every board\ncan be solved."),
  ("themes", "Calm themes\nfor every season."),
  ("level-3", "Big numbers,\nif you like."), // captured with EM_STYLE=numbers
]

func font(_ size: CGFloat) -> NSFont { NSFont(name: "AtkinsonHyperlegible-Bold", size: size) ?? .boldSystemFont(ofSize: size) }

func render(_ w: Int, _ h: Int, _ draw: (CGRect) -> Void) -> NSBitmapImageRep {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: w, height: h)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  draw(CGRect(x: 0, y: 0, width: w, height: h))
  NSGraphicsContext.restoreGraphicsState()
  return rep
}

func save(_ rep: NSBitmapImageRep, _ path: String) {
  // Flatten onto white and write RGB without alpha: both stores reject transparency in screenshots.
  let w = rep.pixelsWide, h = rep.pixelsHigh
  let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
  ctx.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: w, height: h))
  try! FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
  let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
  CGImageDestinationFinalize(dest)
  print("\(w)x\(h) \(path)")
}

func caption(_ text: String, in r: CGRect, size: CGFloat) {
  let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineSpacing = size * 0.08
  let s = NSAttributedString(string: text, attributes: [.font: font(size), .foregroundColor: NSColor.white, .paragraphStyle: p])
  let b = s.boundingRect(with: r.size, options: [.usesLineFragmentOrigin])
  s.draw(with: CGRect(x: r.minX, y: r.midY - b.height / 2, width: r.width, height: b.height), options: [.usesLineFragmentOrigin])
}

/// Accent background, caption in the top band, the screenshot below it with rounded corners and a soft shadow.
func compose(_ input: String, _ out: String, w: Int, h: Int, band: CGFloat, fontSize: CGFloat, shotH: CGFloat, radius: CGFloat) {
  guard let shot = NSImage(contentsOfFile: input) else { print("missing \(input)"); exit(2) }
  let rep = render(w, h) { r in
    accent.setFill(); r.fill()
    caption(shots.first { input.contains("-\($0.0)-") }!.1, in: CGRect(x: 40, y: r.height - band, width: r.width - 80, height: band), size: fontSize)
    let ratio = shot.size.width / shot.size.height
    let sw = shotH * ratio
    let frame = CGRect(x: (r.width - sw) / 2, y: r.height - band - shotH, width: sw, height: shotH)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowBlurRadius = 40; shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28); shadow.set()
    NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius).addClip()
    shot.draw(in: frame)
    NSGraphicsContext.restoreGraphicsState()
  }
  save(rep, out)
}

let out = "\(root)/Builds/store"
try? FileManager.default.removeItem(atPath: out)
for (i, (start, _)) in shots.enumerated() {
  let nn = String(format: "%02d", i + 1)
  let ip = "\(shotsDir)/\(prefix)-\(start)-iphone.png", pad = "\(shotsDir)/\(prefix)-\(start)-ipad.png"
  compose(ip, "\(out)/app-store/iphone/\(nn).png", w: 1290, h: 2796, band: 560, fontSize: 104, shotH: 2140, radius: 72)
  compose(pad, "\(out)/app-store/ipad/\(nn).png", w: 2048, h: 2732, band: 520, fontSize: 112, shotH: 2120, radius: 48)
  compose(ip, "\(out)/play/phone/\(nn).png", w: 1080, h: 2160, band: 440, fontSize: 84, shotH: 1660, radius: 56)
  compose(pad, "\(out)/play/tablet/\(nn).png", w: 1600, h: 2560, band: 480, fontSize: 104, shotH: 1960, radius: 40)
}

// Play icon (512) and feature graphic (1024x500).
let icon = NSImage(contentsOfFile: "\(root)/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png")!
save(render(512, 512) { r in icon.draw(in: r) }, "\(out)/play/icon.png")
save(render(1024, 500) { r in
  accent.setFill(); r.fill()
  let f = CGRect(x: 80, y: 100, width: 300, height: 300)
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(roundedRect: f, xRadius: 66, yRadius: 66).addClip(); icon.draw(in: f)
  NSGraphicsContext.restoreGraphicsState()
  let p = NSMutableParagraphStyle(); p.alignment = .left
  NSAttributedString(string: "Endless Mahjong", attributes: [.font: font(64), .foregroundColor: NSColor.white, .paragraphStyle: p])
    .draw(at: CGPoint(x: 430, y: 260))
  NSAttributedString(string: "Big tiles. No timer.", attributes: [.font: font(44), .foregroundColor: NSColor.white.withAlphaComponent(0.92)])
    .draw(at: CGPoint(x: 432, y: 186))
}, "\(out)/play/feature.png")
