// Long-running AirDrop helper. Keeps the AirDrop sheet open for a file and takes commands on stdin:
//   list            -> {"open":bool,"devices":[{"id":"Name#0","name":"Name","state":"..."}]}
//   send <json ids> -> presses each device; {"sent":[ids],"missing":[ids]}
//   open            -> (re)opens the sheet
// One JSON line out per command.
import AppKit
import ApplicationServices

setvbuf(stdout, nil, _IOLBF, 0)
var file = URL(fileURLWithPath: CommandLine.arguments[1])
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

var sheetOpen = false
var pressed: [String: String] = [:]   // id -> "sending"
var service: NSSharingService?

final class D: NSObject, NSSharingServiceDelegate {
    // Only the current sheet's end counts: a sheet we closed to switch files reports late.
    func sharingService(_ s: NSSharingService, didShareItems items: [Any]) { if s === service { sheetOpen = false } }
    func sharingService(_ s: NSSharingService, didFailToShareItems items: [Any], error: Error) { if s === service { sheetOpen = false } }
}
let d = D()

func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
    var v: AnyObject?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v
}
func walk(_ e: AXUIElement, _ depth: Int = 0, _ f: (AXUIElement) -> Void) {
    f(e); if depth > 30 { return }
    for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(c, depth + 1, f) }
}
/// Device tiles in sheet order, with a stable id "Name#n" (n = occurrence of that name).
func devices() -> [(id: String, name: String, el: AXUIElement)] {
    var out: [(String, String, AXUIElement)] = []
    var seen: [String: Int] = [:]
    walk(AXUIElementCreateApplication(getpid())) { e in
        guard (attr(e, kAXRoleAttribute) as? String) == "AXButton",
              (attr(e, kAXIdentifierAttribute) as? String) == "dd.nodeBody",
              let name = attr(e, kAXHelpAttribute) as? String, !name.isEmpty else { return }
        let n = seen[name, default: 0]; seen[name] = n + 1
        out.append(("\(name)#\(n)", name, e))
    }
    return out
}
func openSheet() {
    guard let s = NSSharingService(named: .sendViaAirDrop) else { return }
    s.delegate = d; service = s
    s.perform(withItems: [file]); sheetOpen = true
}
func reply(_ o: Any) {
    let data = try! JSONSerialization.data(withJSONObject: o)
    print(String(data: data, encoding: .utf8)!)
}
func handle(_ line: String) {
    let cmd = line.split(separator: " ", maxSplits: 1).map(String.init)
    switch cmd.first ?? "" {
    case "open":
        // "open" reopens the sheet if closed; "open <path>" switches the file being shared.
        if cmd.count > 1 && cmd[1] != file.path {
            file = URL(fileURLWithPath: cmd[1]); pressed = [:]; closeSheets(); openSheet()
        } else if !sheetOpen || devicesWindowMissing() { pressed = [:]; openSheet() }
        reply(["ok": true, "file": file.path])
    case "list":
        let list = devices().map { ["id": $0.id, "name": $0.name, "state": pressed[$0.id] ?? ""] }
        reply(["open": sheetOpen && !devicesWindowMissing(), "devices": list])
    case "send":
        let ids = (try? JSONSerialization.jsonObject(with: Data((cmd.count > 1 ? cmd[1] : "[]").utf8))) as? [String] ?? []
        let devs = devices()
        var sent: [String] = [], missing: [String] = []
        for id in ids {
            if let dv = devs.first(where: { $0.id == id }) {
                AXUIElementPerformAction(dv.el, kAXPressAction as CFString)
                pressed[id] = "sending"; sent.append(id)
                usleep(250_000)
            } else { missing.append(id) }
        }
        reply(["sent": sent, "missing": missing])
    default:
        reply(["error": "unknown command"])
    }
}
/// Dismiss any open share sheet so a new one (for another file) can open.
func closeSheets() {
    walk(AXUIElementCreateApplication(getpid())) { e in
        guard (attr(e, kAXRoleAttribute) as? String) == "AXButton" else { return }
        let t = (attr(e, kAXTitleAttribute) as? String) ?? (attr(e, kAXDescriptionAttribute) as? String) ?? ""
        if ["Done", "Cancel"].contains(t) { AXUIElementPerformAction(e, kAXPressAction as CFString) }
    }
    for w in NSApp.windows where w.isVisible { w.orderOut(nil) }
    sheetOpen = false
    RunLoop.current.run(until: Date().addingTimeInterval(0.5))
}
func devicesWindowMissing() -> Bool {
    var found = false
    walk(AXUIElementCreateApplication(getpid())) { e in
        if (attr(e, kAXRoleAttribute) as? String) == "AXWindow" { found = true }
    }
    return !found
}

DispatchQueue.main.async { openSheet() }
Thread.detachNewThread {
    while let line = readLine() {
        let l = line.trimmingCharacters(in: .whitespaces)
        if l.isEmpty { continue }
        DispatchQueue.main.sync { handle(l) }
    }
    exit(0)
}
app.run()
