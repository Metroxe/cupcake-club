// qr.swift <text> <out.png>: a plain black-on-white QR code (used inside the coupon).
import AppKit
import CoreImage
let f = CIFilter(name: "CIQRCodeGenerator")!
f.setValue(CommandLine.arguments[1].data(using: .utf8), forKey: "inputMessage"); f.setValue("M", forKey: "inputCorrectionLevel")
let ci = f.outputImage!.transformed(by: CGAffineTransform(scaleX: 20, y: 20))
let rep = NSBitmapImageRep(cgImage: CIContext().createCGImage(ci, from: ci.extent)!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
