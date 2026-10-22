// Overlays for ad videos (art direction rule 10: real gameplay, large captions on a solid accent band).
// Run: swift tools/ad-cards.swift <out-dir> "<caption with \n>" <accent hex> <name>
// Writes <out-dir>/<name>-caption.png (1080x1920, transparent but for the top band) and <out-dir>/endcard.png.
import AppKit
import CoreText
import ImageIO

let a = CommandLine.arguments
guard a.count == 5 else { print("usage: swift tools/ad-cards.swift <out-dir> <caption> <accent hex> <name>"); exit(2) }
let outDir = a[1], text = a[2].replacingOccurrences(of: "\\n", with: "\n"), hex = a[3], name = a[4]
let root = FileManager.default.currentDirectoryPath
CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "\(root)/assets/fonts/AtkinsonHyperlegible-Bold.ttf") as CFURL, .process, nil)
func color(_ h: String, _ alpha: CGFloat = 1) -> NSColor {
  let v = UInt32(h.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0x4F7F6A
  return NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: alpha)
}
func font(_ s: CGFloat) -> NSFont { NSFont(name: "AtkinsonHyperlegible-Bold", size: s) ?? .boldSystemFont(ofSize: s) }

func png(_ w: Int, _ h: Int, opaque: Bool, _ path: String, _ draw: (CGRect) -> Void) {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                             isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: w, height: h)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  draw(CGRect(x: 0, y: 0, width: w, height: h))
  NSGraphicsContext.restoreGraphicsState()
  let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, rep.cgImage!, nil)
  CGImageDestinationFinalize(dest)
  print(path)
}

func centered(_ s: String, size: CGFloat, in r: CGRect, color c: NSColor = .white) {
  let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineSpacing = size * 0.06
  let t = NSAttributedString(string: s, attributes: [.font: font(size), .foregroundColor: c, .paragraphStyle: p])
  let b = t.boundingRect(with: r.size, options: [.usesLineFragmentOrigin])
  t.draw(with: CGRect(x: r.minX, y: r.midY - b.height / 2, width: r.width, height: b.height), options: [.usesLineFragmentOrigin])
}

try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
let accent = color(hex)

// Caption band: top of the frame (clear of Reels/Stories bottom UI), solid accent, soft rounded bottom.
png(1080, 1920, opaque: false, "\(outDir)/\(name)-caption.png") { r in
  NSColor.clear.setFill(); r.fill()
  let band = CGRect(x: 0, y: r.height - 430, width: r.width, height: 430)
  accent.setFill()
  NSBezierPath(roundedRect: band.insetBy(dx: 0, dy: 0), xRadius: 0, yRadius: 0).fill()
  centered(text, size: 92, in: CGRect(x: 60, y: band.minY + 30, width: r.width - 120, height: band.height - 110))
}

// End card: icon, name, promise, where to get it.
let icon = NSImage(contentsOfFile: "\(root)/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png")!
png(1080, 1920, opaque: true, "\(outDir)/\(name)-endcard.png") { r in
  accent.setFill(); r.fill()
  let f = CGRect(x: (r.width - 420) / 2, y: 1060, width: 420, height: 420)
  NSGraphicsContext.saveGraphicsState()
  let sh = NSShadow(); sh.shadowBlurRadius = 30; sh.shadowOffset = NSSize(width: 0, height: -10); sh.shadowColor = NSColor.black.withAlphaComponent(0.3); sh.set()
  NSBezierPath(roundedRect: f, xRadius: 92, yRadius: 92).fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(roundedRect: f, xRadius: 92, yRadius: 92).addClip(); icon.draw(in: f)
  NSGraphicsContext.restoreGraphicsState()
  centered("Endless Mahjong", size: 96, in: CGRect(x: 40, y: 860, width: r.width - 80, height: 140))
  // Rule 2.9: describe the game; "no countdown", never "no timer" (the app shows a time after a board).
  centered("Big tiles. No countdown.", size: 64, in: CGRect(x: 40, y: 760, width: r.width - 80, height: 100), color: NSColor.white.withAlphaComponent(0.92))
  centered("Free to download", size: 50, in: CGRect(x: 40, y: 520, width: r.width - 80, height: 90), color: NSColor.white.withAlphaComponent(0.88))
}
