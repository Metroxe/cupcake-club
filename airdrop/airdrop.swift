// Opens the AirDrop sheet for a file, then clicks a nearby device automatically.
// Usage: airdrop <file> <device-name-substring>   e.g. ./airdrop store.vcf "Shan Liu"
import AppKit
import ApplicationServices

let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: airdrop <file> <device-name>  (a name is required so it never sends to a stranger)"); exit(1) }
setvbuf(stdout, nil, _IOLBF, 0)
let url = URL(fileURLWithPath: args[1])
let want: String? = args[2].lowercased()

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

final class D: NSObject, NSSharingServiceDelegate {
    func sharingService(_ s: NSSharingService, didShareItems items: [Any]) { print("SENT"); exit(0) }
    func sharingService(_ s: NSSharingService, didFailToShareItems items: [Any], error: Error) { print("FAILED: \(error.localizedDescription)"); exit(2) }
}
let d = D()

func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
    var v: AnyObject?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v
}
func dump(_ e: AXUIElement, _ depth: Int = 0, into out: inout [(AXUIElement, String, String)]) {
    let role = attr(e, kAXRoleAttribute) as? String ?? ""
    let title = [attr(e, kAXTitleAttribute), attr(e, kAXDescriptionAttribute), attr(e, kAXValueAttribute)]
        .compactMap { $0 as? String }.filter { !$0.isEmpty }.joined(separator: " | ")
    out.append((e, role, title))
    if depth > 25 { return }
    for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { dump(c, depth + 1, into: &out) }
}

DispatchQueue.main.async {
    guard let s = NSSharingService(named: .sendViaAirDrop) else { print("no AirDrop service"); exit(3) }
    s.delegate = d
    guard s.canPerform(withItems: [url]) else { print("cannot AirDrop this file"); exit(3) }
    s.perform(withItems: [url])
    print("AirDrop sheet open; looking for devices…")
    var tries = 0
    Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { t in
        tries += 1
        let me = AXUIElementCreateApplication(getpid())
        var all: [(AXUIElement, String, String)] = []
        dump(me, into: &all)
        if ProcessInfo.processInfo.environment["AIRDROP_DEBUG"] != nil {
            for (_, r, n) in all where !n.isEmpty || r == "AXButton" { print("  \(r): \(n)") }
        }
        let skip = ["cancel", "done", "close", "airdrop", "learn more", "allow me to be discovered", "no people found", "share"]
        let buttons = all.filter { item in item.1 == "AXButton" && !item.2.isEmpty && !skip.contains(where: { s in item.2.lowercased().hasPrefix(s) }) }
        let matches = buttons.filter { $0.2.lowercased().contains(want!) }
        if matches.count > 1 { print("AMBIGUOUS: \(matches.map { $0.2 }) all match; use a more exact name"); exit(5) }
        let pick = matches.first
        if let (el, _, name) = pick {
            print("clicking: \(name)")
            AXUIElementPerformAction(el, kAXPressAction as CFString)
            t.invalidate()
        } else if tries > 30 { print("no device found in 30s"); exit(4) }
    }
}
app.run()
