import AppKit
let S: CGFloat = 512
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let bg = NSGradient(colors: [NSColor(red: 0.86, green: 0.16, blue: 0.18, alpha: 1), NSColor(red: 0.08, green: 0.42, blue: 0.24, alpha: 1)])!
bg.draw(in: NSRect(x: 0, y: 0, width: S, height: S), angle: -60)
// sprinkles
let colors: [NSColor] = [.white, .systemYellow, .systemTeal, .systemOrange]
srand48(7)
for _ in 0..<70 {
  let x = CGFloat(drand48()) * S, y = CGFloat(drand48()) * S
  let p = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 22, height: 7), xRadius: 3.5, yRadius: 3.5)
  var t = AffineTransform(); t.translate(x: x, y: y); t.rotate(byDegrees: CGFloat(drand48()) * 180); t.translate(x: -x, y: -y)
  p.transform(using: t); colors.randomElement()!.withAlphaComponent(0.55).setFill(); p.fill()
}
let cup = "🧁" as NSString
cup.draw(at: NSPoint(x: 106, y: 150), withAttributes: [.font: NSFont.systemFont(ofSize: 270)])
let para = NSMutableParagraphStyle(); para.alignment = .center
let shadow = NSShadow(); shadow.shadowBlurRadius = 6; shadow.shadowColor = NSColor.black.withAlphaComponent(0.35); shadow.shadowOffset = NSSize(width: 0, height: -3)
("CUPCAKE CLUB" as NSString).draw(in: NSRect(x: 0, y: 62, width: S, height: 70), withAttributes: [.font: NSFont.systemFont(ofSize: 44, weight: .black), .foregroundColor: NSColor.white, .paragraphStyle: para, .shadow: shadow])
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
