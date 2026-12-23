import Cocoa
import WebKit

/// The panel window. The touch driver (ajvwhite/MacXeneonEdgeTouchDriver) only clicks
/// without activating the target app when the window under the finger reads to
/// Accessibility as a floating dialog whose focus cannot be set. Report exactly that,
/// and answer every hit test with the window itself so the driver never sees WebKit's
/// out-of-process elements (their owner pid differs and it rejects the tap).
final class CorsairPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func accessibilityHitTest(_ point: NSPoint) -> Any? { TouchTrace.note("hit"); return UserDefaults.standard.bool(forKey: "touchHitView") ? (contentView ?? self) : self }
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { TouchTrace.note("role"); return .window }
    override func accessibilitySubrole() -> NSAccessibility.Subrole? { TouchTrace.note("subrole"); return .dialog }
    override func isAccessibilityFocused() -> Bool { TouchTrace.note("focused"); return false }
    override func isAccessibilityMinimized() -> Bool { TouchTrace.note("minimized"); return false }
    override func isAccessibilitySelectorAllowed(_ selector: Selector) -> Bool {
        if selector == #selector(setAccessibilityFocused(_:)) { TouchTrace.note("settable"); return false }
        return super.isAccessibilitySelectorAllowed(selector)
    }
}

/// Counts the Accessibility questions the touch driver asks about the panel during one tap, and
/// logs the counts once the questions stop. The driver asks them in a fixed order and gives up at
/// the first wrong answer, so the counts show how far it got. Main thread only; nothing but counts.
/// The app's own TouchCheck asks the same questions and is counted too: a line within a few
/// seconds of a `check` line, with counts in the ratio 3:3:2:2:2, is that check and not a tap.
enum TouchTrace {
    private static var counts: [String: Int] = [:]
    private static var pending = false
    private static var began = 0.0
    private static var slowest = 0.0
    private static var last = 0.0
    static func note(_ what: String) {
        let now = CFAbsoluteTimeGetCurrent()
        if counts.isEmpty { began = now; slowest = 0 } else { slowest = max(slowest, now - last) }
        last = now
        counts[what, default: 0] += 1
        guard !pending else { return }
        pending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            let c = counts; counts = [:]; pending = false
            let text = ["hit", "role", "subrole", "focused", "settable", "minimized"].map { "\($0) \(c[$0] ?? 0)" }.joined(separator: ", ")
            Log.write("[touch] asked: \(text); over \(Int((last - began) * 1000)) ms, longest gap \(Int(slowest * 1000)) ms; app active \(NSApp.isActive)")
        }
    }
}

/// The application object. The touch driver's hit test arrives here first, and AppKit is meant to
/// hand it to the window under the point. When AppKit answers with the application instead, the
/// driver finds no window and rejects the tap, so a point inside the visible panel is always
/// answered with the panel.
final class CorsairApplication: NSApplication {
    private var said = ""
    override func accessibilityHitTest(_ point: NSPoint) -> Any? {
        let found = super.accessibilityHitTest(point)
        guard let panel = windows.first(where: { $0 is CorsairPanel }), panel.isVisible else { return found }
        let inside = panel.frame.contains(point)
        let line = "AppKit answered \(found.map { "\(type(of: $0))" } ?? "nothing"); point inside the panel \(inside); panel on the active Space \(panel.isOnActiveSpace)"
        if line != said { said = line; Log.write("[touch] hit test: \(line)") }
        if inside, !(found is NSWindow) { return panel }
        return found
    }
}

final class CorsairWeb: WKWebView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// A small bounded log at ~/Library/Logs/CorsairCtrl/app.log. Never holds prompt text.
enum Log {
    static let url = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/CorsairCtrl/app.log")
    private static let stamp: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm:ss"; return f
    }()
    static func write(_ line: String) {
        let text = "\(stamp.string(from: Date())) \(line)\n"
        print(text, terminator: "")
        let fm = FileManager.default
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        // At 1 MB the log becomes app.log.1, replacing the one before, so the last stretch is always kept.
        if let size = (try? fm.attributesOfItem(atPath: url.path))?[.size] as? Int, size > 1_000_000 {
            let old = url.appendingPathExtension("1")
            try? fm.removeItem(at: old)
            try? fm.moveItem(at: url, to: old)
        }
        guard let data = text.data(using: .utf8) else { return }
        if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(data); try? h.close() }
        else { try? data.write(to: url) }
    }
}
