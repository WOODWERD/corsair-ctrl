import Cocoa
import ApplicationServices

/// Keeps new windows off the Corsair.
///
/// macOS opens an app's next window on the display its last one was on, so an app that
/// was once on the Corsair keeps coming back to it. With the switch on in Settings, a
/// window that first appears on the Corsair is moved to the main display, unless its app
/// is on the allow-list. See the 2026-12-07 decision in spec.md.
///
/// Only a window that is new is moved, and only once: one that was there when the switch
/// was turned on, or that is dragged there, is left alone. The move is shown on the panel
/// with Undo and Allow.
///
/// The window list and every Accessibility call run on this class's own queue. The main
/// thread only hands over the two display rectangles once a second.
final class Doorman {
    struct Move { let seq: Int; let app: String; let at: Double }

    /// Called on the main thread when a window was moved or put back.
    var onChange: (() -> Void)?
    /// Called on the main thread with a line for the footer and the log.
    var onNote: ((String) -> Void)?

    // Read and written on the main thread.
    private(set) var on = UserDefaults.standard.bool(forKey: "doorman")
    private(set) var allow: [String: String] =
        (UserDefaults.standard.dictionary(forKey: "doormanAllow") as? [String: String]) ?? ["com.spotify.client": "Spotify"]
    private(set) var last: Move?

    // Touched only on the queue.
    private let queue = DispatchQueue(label: "com.woodwerd.corsairctrl.doorman")
    private var primed = false
    private var known: Set<CGWindowID> = []
    private var born: [CGWindowID: Double] = [:]
    private var seq = 0
    private var moved: (window: AXUIElement, was: CGRect, app: String, bundle: String)?

    /// A new window has this long to show up on the Corsair. An app often makes a window
    /// first and puts it where its last one was a moment later.
    private static let grace = 3.0

    var allowList: [[String: String]] {
        allow.map { ["id": $0.key, "name": $0.value] }.sorted { ($0["name"] ?? "") < ($1["name"] ?? "") }
    }

    func set(on value: Bool) {
        on = value
        UserDefaults.standard.set(value, forKey: "doorman")
        last = nil
        queue.async { self.primed = false; self.known = []; self.born = [:]; self.moved = nil }
    }

    func allow(id: String, name: String) {
        allow[id] = name
        UserDefaults.standard.set(allow, forKey: "doormanAllow")
    }

    func disallow(id: String) {
        allow[id] = nil
        UserDefaults.standard.set(allow, forKey: "doormanAllow")
    }

    /// `corsair` and `main` are in window-server coordinates (origin top left of the main
    /// screen); `main` is the part of the main display a window may use. `skip` holds
    /// bundle identifiers that are left alone besides the allow-list.
    func tick(corsair: CGRect, main: CGRect, skip: Set<String>) {
        guard on else { return }
        let allowed = Set(allow.keys).union(skip)
        queue.async { self.run(corsair, main, allowed) }
    }

    /// Puts the last moved window back where it opened. With `allowIt`, its app joins the allow-list.
    func undo(allowIt: Bool) {
        last = nil
        queue.async {
            guard let m = self.moved else { return }
            self.moved = nil
            Self.place(m.window, m.was)
            Log.write("[door] \(m.app) window put back on the Corsair\(allowIt ? "; \(m.app) is now allowed there" : "")")
            DispatchQueue.main.async {
                if allowIt { self.allow(id: m.bundle, name: m.app) }
                self.onNote?(allowIt ? "\(m.app) is allowed on the Corsair" : "\(m.app) window put back")
                self.onChange?()
            }
        }
    }

    private func run(_ corsair: CGRect, _ main: CGRect, _ allowed: Set<String>) {
        guard let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return }
        var byID: [CGWindowID: [String: Any]] = [:]
        for w in list { if let n = w[kCGWindowNumber as String] as? CGWindowID { byID[n] = w } }
        let ids = Set(byID.keys)
        // The first look after the switch goes on: everything already open is left alone.
        guard primed else { primed = true; known = ids; return }
        let now = CFAbsoluteTimeGetCurrent()
        for id in ids.subtracting(known) { born[id] = now; }
        known = ids
        guard !born.isEmpty else { return }
        // A window that appears while the mouse button is down is being dragged there by hand.
        let dragging = CGEventSource.buttonState(.combinedSessionState, button: .left)
        for (id, at) in born {
            guard now - at <= Self.grace, let w = byID[id] else { born[id] = nil; continue }
            guard (w[kCGWindowLayer as String] as? Int32 ?? 1) == 0,
                  (w[kCGWindowAlpha as String] as? Double ?? 0) > 0,
                  let raw = w[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: raw),
                  rect.width >= 200, rect.height >= 100 else { continue }
            guard corsair.contains(CGPoint(x: rect.midX, y: rect.midY)) else { continue }   // may still be on its way there
            let pid = w[kCGWindowOwnerPID as String] as? pid_t ?? 0
            guard !dragging, pid != ProcessInfo.processInfo.processIdentifier,
                  let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular,
                  let bundle = app.bundleIdentifier, !allowed.contains(bundle) else { born[id] = nil; continue }
            // Accessibility can be a moment behind the window server: an unsettled window is tried again next second.
            if move(pid: pid, name: app.localizedName ?? bundle, bundle: bundle, from: rect, to: main) { born[id] = nil }
        }
    }

    /// False when Accessibility does not show the window yet, so it is worth another try.
    private func move(pid: pid_t, name: String, bundle: String, from rect: CGRect, to main: CGRect) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1)
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &ref) == .success,
              let windows = ref as? [AXUIElement] else { return false }
        // Accessibility has no window number, so find the window by where it is.
        guard let win = windows.first(where: { w in
            guard let f = Self.frame(of: w) else { return false }
            return abs(f.minX - rect.minX) < 4 && abs(f.minY - rect.minY) < 4 && abs(f.width - rect.width) < 4 && abs(f.height - rect.height) < 4
        }) else {
            // Accessibility lists only the windows on the desktops that are showing. With an app full
            // screen on the Corsair, a new window lands on the Corsair's desktop behind it, and cannot
            // be reached from here. Say so once it is clear the window is not just late.
            if windows.isEmpty || CFAbsoluteTimeGetCurrent() - (born.values.min() ?? 0) > 2 {
                Log.write("[door] a new \(name) window is on a Corsair desktop that is not showing; it cannot be moved from here")
                return true
            }
            return false
        }
        // Only an ordinary window: not a sheet, a dialog or a palette, and not one that is full screen.
        var sub: CFTypeRef?, fs: CFTypeRef?
        AXUIElementCopyAttributeValue(win, kAXSubroleAttribute as CFString, &sub)
        AXUIElementCopyAttributeValue(win, "AXFullScreen" as CFString, &fs)
        guard sub as? String == (kAXStandardWindowSubrole as String), fs as? Bool != true else { return true }

        let size = CGSize(width: min(rect.width, main.width - 80), height: min(rect.height, main.height - 60))
        let target = CGRect(x: (main.midX - size.width / 2).rounded(), y: (main.midY - size.height / 2).rounded(),
                            width: size.width, height: size.height)
        Self.place(win, target)
        // Trust where the window ended up, not the return codes.
        guard let now = Self.frame(of: win), main.contains(CGPoint(x: now.midX, y: now.midY)) else {
            Log.write("[door] a new \(name) window opened on the Corsair and would not be moved")
            return true
        }
        seq += 1
        moved = (win, rect, name, bundle)
        let m = Move(seq: seq, app: name, at: Date().timeIntervalSince1970)
        Log.write("[door] a new \(name) window opened on the Corsair; moved to the main display")
        DispatchQueue.main.async { self.last = m; self.onChange?() }
        return true
    }

    private static func frame(of win: AXUIElement) -> CGRect? {
        var pr: CFTypeRef?, sr: CFTypeRef?
        guard AXUIElementCopyAttributeValue(win, kAXPositionAttribute as CFString, &pr) == .success,
              AXUIElementCopyAttributeValue(win, kAXSizeAttribute as CFString, &sr) == .success,
              let pv = pr, let sv = sr else { return nil }
        var p = CGPoint.zero, s = CGSize.zero
        AXValueGetValue(pv as! AXValue, .cgPoint, &p)
        AXValueGetValue(sv as! AXValue, .cgSize, &s)
        return CGRect(origin: p, size: s)
    }

    private static func place(_ win: AXUIElement, _ rect: CGRect) {
        var p = rect.origin, z = rect.size
        guard let pv = AXValueCreate(.cgPoint, &p), let zv = AXValueCreate(.cgSize, &z) else { return }
        // Position, size, position: a window resized on the way can end up short of where it was sent.
        AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, pv)
        AXUIElementSetAttributeValue(win, kAXSizeAttribute as CFString, zv)
        AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, pv)
    }
}
