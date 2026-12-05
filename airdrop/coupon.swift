import AppKit
let W: CGFloat = 900, H: CGFloat = 1300
let logo = NSImage(contentsOfFile: CommandLine.arguments[1])!
let qr = NSImage(contentsOfFile: CommandLine.arguments[2])!
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGradient(colors: [NSColor(red: 0.86, green: 0.16, blue: 0.18, alpha: 1), NSColor(red: 0.08, green: 0.42, blue: 0.24, alpha: 1)])!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -60)
let card = NSBezierPath(roundedRect: NSRect(x: 50, y: 50, width: W-100, height: H-100), xRadius: 48, yRadius: 48)
NSColor.white.setFill(); card.fill()
let clip = NSBezierPath(ovalIn: NSRect(x: W/2-110, y: H-330, width: 220, height: 220)); NSGraphicsContext.saveGraphicsState(); clip.addClip()
logo.draw(in: NSRect(x: W/2-110, y: H-330, width: 220, height: 220)); NSGraphicsContext.restoreGraphicsState()
let p = NSMutableParagraphStyle(); p.alignment = .center
let ink = NSColor(red: 0.08, green: 0.22, blue: 0.14, alpha: 1)
func t(_ s: String, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight, _ c: NSColor = ink) {
  (s as NSString).draw(in: NSRect(x: 60, y: y, width: W-120, height: size*1.4), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: c, .paragraphStyle: p])
}
t("ONE FREE CUPCAKE", H-430, 64, .black, NSColor(red: 0.80, green: 0.10, blue: 0.14, alpha: 1))
t("Santa dropped you a gift 🎅", H-490, 34, .semibold)
qr.draw(in: NSRect(x: W/2-245, y: 285, width: 490, height: 490))
t("Show this at the counter", 215, 36, .bold)
t("Code SD-7K2P · 322 Water St, Vancouver", 160, 28, .medium, .gray)
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[3]))
