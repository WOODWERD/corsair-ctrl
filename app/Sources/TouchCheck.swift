import Cocoa
import ApplicationServices

/// Asks the questions the touch driver asks before it lets a tap through, and logs the answers.
///
/// The driver only says "contact rejected". This says which of its conditions failed: who answers
/// the Accessibility hit test under the panel, whether the panel reads as a floating dialog whose
/// focus cannot be set, and which window the window server puts first at that point.
/// It runs off the main thread, because the hit test is answered by this app's own main thread.
/// Only app names, roles and sizes are logged.
enum TouchCheck {
    private static let work = DispatchQueue(label: "com.woodwerd.corsairctrl.touchcheck", qos: .utility)

    static func run(_ why: String) {
        work.asyncAfter(deadline: .now() + 2) {
            let me = ProcessInfo.processInfo.processIdentifier
            guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
                Log.write("[touch] check (\(why)): no window list"); return
            }
            func rect(_ w: [String: Any]) -> CGRect? {
                (w[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) }
            }
            guard let mine = list.first(where: { ($0[kCGWindowOwnerPID as String] as? Int32) == me && (rect($0)?.width ?? 0) > 100 }),
                  let frame = rect(mine) else {
                Log.write("[touch] check (\(why)): the panel is not on screen"); return
            }
            var out: [String] = []
            for (name, p) in [("centre", CGPoint(x: frame.midX, y: frame.midY)), ("low left", CGPoint(x: frame.minX + 200, y: frame.maxY - 40))] {
                var parts: [String] = []
                // The window server's first visible window at the point.
                if let top = list.first(where: { (($0[kCGWindowAlpha as String] as? Double) ?? 0) > 0 && (rect($0)?.contains(p) ?? false) }) {
                    let owner = top[kCGWindowOwnerPID as String] as? Int32
                    let layer = top[kCGWindowLayer as String] as? Int32 ?? -1
                    let r = rect(top) ?? .zero
                    parts.append(owner == me ? "first window is the panel, layer \(layer), same frame \(r == frame)"
                                 : "first window is \(top[kCGWindowOwnerName as String] as? String ?? "?"), layer \(layer), \(Int(r.width))×\(Int(r.height))")
                } else { parts.append("no window at the point") }
                // The Accessibility hit test.
                let sys = AXUIElementCreateSystemWide()
                AXUIElementSetMessagingTimeout(sys, 1)
                var el: AXUIElement?
                let t0 = Date()
                let err = AXUIElementCopyElementAtPosition(sys, Float(p.x), Float(p.y), &el)
                let ms = Int(Date().timeIntervalSince(t0) * 1000)
                if err == .success, let e = el {
                    func read(_ a: String) -> Any? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
                    var pid: pid_t = 0; AXUIElementGetPid(e, &pid)
                    let app = pid == me ? "the panel's app" : (NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)")
                    var settable: DarwinBoolean = true
                    let se = AXUIElementIsAttributeSettable(e, kAXFocusedAttribute as CFString, &settable)
                    var size = CGSize.zero, pos = CGPoint.zero
                    if let v = read(kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &size) }
                    if let v = read(kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &pos) }
                    parts.append("hit test \(ms) ms answered by \(app): role \(read(kAXRoleAttribute) as? String ?? "none"), subrole \(read(kAXSubroleAttribute) as? String ?? "none"), focused \((read(kAXFocusedAttribute) as? Bool).map { "\($0)" } ?? "unread"), focus settable \(se == .success ? "\(settable.boolValue)" : "error \(se.rawValue)"), frame matches \(CGRect(origin: pos, size: size) == frame)")
                } else { parts.append("hit test failed, error \(err.rawValue), \(ms) ms") }
                out.append("\(name): " + parts.joined(separator: "; "))
            }
            // What the app itself exposes as windows, and where the screens are.
            let appEl = AXUIElementCreateApplication(me)
            var wv: CFTypeRef?
            let we = AXUIElementCopyAttributeValue(appEl, kAXWindowsAttribute as CFString, &wv)
            let axWindows = (wv as? [AXUIElement])?.count ?? -1
            var viaApp: AXUIElement?
            let ae = AXUIElementCopyElementAtPosition(appEl, Float(frame.midX), Float(frame.midY), &viaApp)
            var viaRole: CFTypeRef?
            if let v = viaApp { AXUIElementCopyAttributeValue(v, kAXRoleAttribute as CFString, &viaRole) }
            let screens = DispatchQueue.main.sync { NSScreen.screens.map { "\($0.frame)" }.joined(separator: " ") }
            out.append("AX windows \(axWindows) (error \(we.rawValue)); hit through the app element: \(viaRole as? String ?? "none") (error \(ae.rawValue)); panel frame \(frame); screens \(screens)")
            Log.write("[touch] check (\(why)): " + out.joined(separator: " | "))
            // A separate process asks the same questions from outside, as the driver does.
            if let path = UserDefaults.standard.string(forKey: "touchProbe"), FileManager.default.isExecutableFile(atPath: path) {
                let p = Process(), pipe = Pipe()
                p.executableURL = URL(fileURLWithPath: path); p.standardOutput = pipe; p.standardError = pipe
                if (try? p.run()) != nil {
                    let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                    p.waitUntilExit()
                    for line in text.split(separator: "\n").prefix(24) { Log.write("[touch] probe: \(line)") }
                }
            }
        }
    }
}
