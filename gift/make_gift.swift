// Builds a wrapped gift box as gift.usdz (opens in AR Quick Look on iPhone) plus preview.png.
// Usage: swift make_gift.swift [out-dir] [tag text]
import SceneKit
import AppKit

let args = CommandLine.arguments
let outDir = URL(fileURLWithPath: args.count > 1 ? args[1] : ".")
let tag = args.count > 2 ? args[2] : "Santa Drop"

func mat(_ c: NSColor, metal: CGFloat = 0, rough: CGFloat = 0.5) -> SCNMaterial {
    let m = SCNMaterial(); m.lightingModel = .physicallyBased
    m.diffuse.contents = c; m.metalness.contents = metal; m.roughness.contents = rough; return m
}
let paper = mat(NSColor(red: 0.62, green: 0.02, blue: 0.05, alpha: 1), rough: 0.45)   // Santa red
let lidPaper = mat(NSColor(red: 0.55, green: 0.01, blue: 0.04, alpha: 1), rough: 0.45)
let gold = mat(NSColor(red: 0.98, green: 0.78, blue: 0.30, alpha: 1), metal: 0.85, rough: 0.25)
let white = mat(.white, rough: 0.7)

let root = SCNNode()
func add(_ g: SCNGeometry, _ m: SCNMaterial, _ p: SCNVector3, to parent: SCNNode = root) -> SCNNode {
    g.materials = [m]; let n = SCNNode(geometry: g); n.position = p; parent.addChildNode(n); return n
}
// units: metres (AR scale) -> a 20 cm box
let s: CGFloat = 0.2
_ = add(SCNBox(width: s, height: s*0.75, length: s, chamferRadius: 0.004), paper, SCNVector3(0, s*0.375, 0))
_ = add(SCNBox(width: s*0.16, height: s*0.752, length: s*1.004, chamferRadius: 0), gold, SCNVector3(0, s*0.375, 0))
_ = add(SCNBox(width: s*1.004, height: s*0.752, length: s*0.16, chamferRadius: 0), gold, SCNVector3(0, s*0.375, 0))
let lid = SCNNode(); lid.name = "lid"; lid.position = SCNVector3(0, s*0.75, 0); root.addChildNode(lid)
_ = add(SCNBox(width: s*1.08, height: s*0.2, length: s*1.08, chamferRadius: 0.004), lidPaper, SCNVector3(0, s*0.1, 0), to: lid)
_ = add(SCNBox(width: s*0.16, height: s*0.202, length: s*1.084, chamferRadius: 0), gold, SCNVector3(0, s*0.1, 0), to: lid)
_ = add(SCNBox(width: s*1.084, height: s*0.202, length: s*0.16, chamferRadius: 0), gold, SCNVector3(0, s*0.1, 0), to: lid)
// bow: two loops + knot
for side: CGFloat in [-1, 1] {
    let loop = add(SCNTorus(ringRadius: s*0.13, pipeRadius: s*0.035), gold, SCNVector3(side*s*0.12, s*0.27, 0), to: lid)
    loop.eulerAngles = SCNVector3(CGFloat.pi/2, 0, side * 0.5)
}
_ = add(SCNSphere(radius: s*0.06), gold, SCNVector3(0, s*0.24, 0), to: lid)
// gift tag
let text = SCNText(string: tag, extrusionDepth: 0.6); text.font = NSFont.systemFont(ofSize: 10, weight: .heavy); text.flatness = 0.2
text.materials = [white]
let tn = SCNNode(geometry: text)
let (mn, mx) = tn.boundingBox; let k = (s*0.85) / CGFloat(mx.x - mn.x)
tn.scale = SCNVector3(k, k, k); tn.position = SCNVector3(-CGFloat(mx.x - mn.x)*k/2, s*0.3, s*0.501)
root.addChildNode(tn)
// idle animation: gentle wobble of the lid (AR Quick Look plays the first animation)
let wobble = CABasicAnimation(keyPath: "eulerAngles.z"); wobble.fromValue = -0.06; wobble.toValue = 0.06
wobble.duration = 0.6; wobble.autoreverses = true; wobble.repeatCount = .infinity
lid.addAnimation(wobble, forKey: "wobble")

let built = SCNScene(); built.rootNode.addChildNode(root)
let usdz = outDir.appendingPathComponent("gift.usdz")
print(built.write(to: usdz, options: nil, delegate: nil, progressHandler: nil) ? "wrote \(usdz.path)" : "USDZ export FAILED")

// preview render: load the exported file back, so the preview shows what the phone gets
let scene = try! SCNScene(url: usdz, options: nil)
let cam = SCNNode(); cam.camera = SCNCamera(); cam.camera!.fieldOfView = 35; cam.camera!.zNear = 0.01
cam.position = SCNVector3(s*1.6, s*1.5, s*2.6); cam.look(at: SCNVector3(0, s*0.45, 0)); scene.rootNode.addChildNode(cam)
let key = SCNNode(); key.light = SCNLight(); key.light!.type = .directional; key.light!.intensity = 1400
key.eulerAngles = SCNVector3(-0.9, 0.6, 0); scene.rootNode.addChildNode(key)
let amb = SCNNode(); amb.light = SCNLight(); amb.light!.type = .ambient; amb.light!.intensity = 500; scene.rootNode.addChildNode(amb)
scene.background.contents = NSColor(red: 0.06, green: 0.10, blue: 0.20, alpha: 1)
let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil); r.scene = scene; r.pointOfView = cam
let img = r.snapshot(atTime: 0, with: CGSize(width: 900, height: 900), antialiasingMode: .multisampling4X)
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent("preview.png"))
print("wrote preview.png")
