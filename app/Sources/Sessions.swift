import Foundation

struct Session: Codable {
    var id: String
    var cwd: String
    var state: String      // needs | working | done | idle
    var since: Double      // when it entered this state
    var last: String       // short activity line; never prompt text
    var active: Double     // most recent event of any kind
    var saved: Bool?       // saved for later: kept until released
    var closed: Bool?      // its session has ended; only a saved one is kept past that
}

/// Keeps the most recently active Claude Code sessions for the board's list: the newest
/// 24, and every session saved for later however old. A saved session stays when it
/// ends, marked closed. Saved to disk so the board survives an app restart. Prompt
/// text and tool input are discarded.
final class SessionStore {
    private(set) var sessions: [String: Session] = [:]
    private(set) var lastEvent: Double = 0
    private let url: URL
    private let keep = 24

    init(dir: URL) {
        url = dir.appendingPathComponent("sessions.json")
        if let d = try? Data(contentsOf: url), let list = try? JSONDecoder().decode([Session].self, from: d) {
            for s in list { sessions[s.id] = s }
        }
    }

    private func save() {
        let byNewest = sessions.values.sorted { $0.active > $1.active }
        let list = byNewest.filter { $0.saved == true } + byNewest.filter { $0.saved != true }.prefix(keep)
        sessions = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        if let d = try? JSONEncoder().encode(list) { try? d.write(to: url, options: .atomic) }
    }

    /// Everything the board lists, newest first. The page sorts it into its groups.
    var board: [Session] { sessions.values.sorted { $0.active > $1.active } }

    /// Parks a session (the board's Parked group; the mark is still called saved), or releases it. A released session that has ended leaves the board.
    func setSaved(_ id: String, _ on: Bool) -> String? {
        guard var s = sessions[id] else { return nil }
        let name = SessionStore.folder(s)
        if !on, s.closed == true { sessions[id] = nil; save(); return "Released \(name); its session had ended" }
        s.saved = on ? true : nil
        sessions[id] = s
        save()
        return on ? "Parked \(name)" : "Released \(name)"
    }

    /// Takes a session off the board. Its next event puts it back.
    func dismiss(_ id: String) -> String? {
        guard let s = sessions[id] else { return nil }
        sessions[id] = nil
        save()
        return "Dismissed \(SessionStore.folder(s))"
    }

    /// The name a card shows for where its session runs: the last part of its folder.
    /// A session started in the Claude app without a folder runs in a space the app makes,
    /// `…/Claude/scratch-workspaces/<id>/<id>/scratch-<date>-<code>`; that name means nothing
    /// to a person, so it reads "No folder". The pattern is the app's own: if it changes,
    /// the folder name shows as before.
    static func folder(_ s: Session) -> String {
        guard !s.cwd.isEmpty else { return String(s.id.prefix(8)) }
        let last = URL(fileURLWithPath: s.cwd).lastPathComponent
        if s.cwd.contains("/Claude/scratch-workspaces/"), last.hasPrefix("scratch-") { return "No folder" }
        return last
    }

    private static func short(_ text: String, _ n: Int = 90) -> String {
        let one = text.replacingOccurrences(of: "\n", with: " ")
        return one.count > n ? String(one.prefix(n - 1)) + "…" : one
    }

    private static func toolName(_ raw: String) -> String {
        // mcp__server__tool reads better as its last part
        raw.hasPrefix("mcp__") ? (raw.components(separatedBy: "__").last ?? raw) : raw
    }

    /// Applies one hook event. Returns a one-line description for the log, or nil if ignored.
    func handle(_ j: [String: Any]) -> String? {
        guard let ev = j["hook_event_name"] as? String,
              let sid = j["session_id"] as? String, !sid.isEmpty else { return nil }
        let now = Date().timeIntervalSince1970
        let cwd = j["cwd"] as? String ?? ""
        lastEvent = now

        if ev == "SessionEnd" {
            let name = sessions[sid].map(SessionStore.folder) ?? String(sid.prefix(8))
            if var kept = sessions[sid], kept.saved == true {
                kept.closed = true; kept.state = "idle"; kept.since = now; kept.last = "Closed"
                sessions[sid] = kept
            } else {
                sessions[sid] = nil
            }
            save()
            return "SessionEnd \(name)"
        }

        var s = sessions[sid] ?? Session(id: sid, cwd: cwd, state: "idle", since: now, last: "", active: now)
        if !cwd.isEmpty { s.cwd = cwd }
        s.closed = nil
        s.active = now
        func mark(_ state: String, _ last: String?) {
            if s.state != state { s.state = state; s.since = now }
            if let last { s.last = last }
        }
        switch ev {
        case "SessionStart": mark("idle", "Session started")
        case "UserPromptSubmit": mark("working", "Prompt sent")
        case "PreToolUse": mark("working", "Using \(SessionStore.toolName(j["tool_name"] as? String ?? "a tool"))")
        case "PostToolUse": mark("working", nil)
        case "Stop": mark("done", "Finished")
        case "Notification":
            let msg = j["message"] as? String ?? ""
            let low = msg.lowercased()
            if low.contains("waiting for your input") || low.contains("idle") {
                // Claude is simply waiting for the next prompt. That is Done, not Needs you.
                if s.state == "working" { mark("done", "Waiting for your reply") }
            } else {
                mark("needs", msg.isEmpty ? "Needs you" : SessionStore.short(msg))
            }
        default: break
        }
        sessions[sid] = s
        save()
        return "\(ev) \(SessionStore.folder(s))"
    }

    /// Tapping a finished card counts as having seen it.
    func markRead(_ id: String) {
        guard var s = sessions[id], s.state == "done" else { return }
        s.state = "idle"; s.since = Date().timeIntervalSince1970
        sessions[id] = s
        save()
    }
}
