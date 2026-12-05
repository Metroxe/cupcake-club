// Renders the walk-by promo image AirDropped to returning visitors: logo, offer, and a QR that opens
// Messages with the join code filled in.  swiftc promo.swift -o promo && ./promo logo.jpg ../assets/promo.png
import AppKit
import CoreImage
let W: CGFloat = 900, H: CGFloat = 1300
let logo = NSImage(contentsOfFile: CommandLine.arguments[1])!
let f = CIFilter(name: "CIQRCodeGenerator")!
f.setValue("sms:+17796251378&body=K-AE7UEH".data(using: .utf8), forKey: "inputMessage"); f.setValue("M", forKey: "inputCorrectionLevel")
let ci = f.outputImage!.transformed(by: CGAffineTransform(scaleX: 16, y: 16))
let qrRep = NSCIImageRep(ciImage: ci); let qr = NSImage(size: qrRep.size); qr.addRepresentation(qrRep)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGradient(colors: [NSColor(red: 0.86, green: 0.16, blue: 0.18, alpha: 1), NSColor(red: 0.08, green: 0.42, blue: 0.24, alpha: 1)])!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -60)
NSColor.white.setFill(); NSBezierPath(roundedRect: NSRect(x: 50, y: 50, width: W-100, height: H-100), xRadius: 48, yRadius: 48).fill()
let clip = NSBezierPath(ovalIn: NSRect(x: W/2-100, y: H-310, width: 200, height: 200)); NSGraphicsContext.saveGraphicsState(); clip.addClip()
logo.draw(in: NSRect(x: W/2-100, y: H-310, width: 200, height: 200)); NSGraphicsContext.restoreGraphicsState()
let p = NSMutableParagraphStyle(); p.alignment = .center
let ink = NSColor(red: 0.08, green: 0.22, blue: 0.14, alpha: 1)
func t(_ s: String, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight, _ c: NSColor = ink) {
  (s as NSString).draw(in: NSRect(x: 60, y: y, width: W-120, height: size*1.4), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: c, .paragraphStyle: p])
}
t("WELCOME BACK!", H-400, 64, .black, NSColor(red: 0.80, green: 0.10, blue: 0.14, alpha: 1))
t("Santa Drop: 2-for-1 red velvet today 🎅", H-460, 36, .semibold)
qr.draw(in: NSRect(x: W/2-215, y: 330, width: 430, height: 430))
t("Scan to text us and join Cupcake Club", 250, 32, .bold)
t("Or text K-AE7UEH to (779) 625-1378", 200, 28, .medium, .gray)
t("322 Water St, Gastown · steps away", 150, 26, .medium, .gray)
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
