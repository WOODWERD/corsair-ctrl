import Cocoa

/// The state of open WOODWERD Loop reviews, for cards on the Agents board.
///
/// A Loop review runs in a Claude thread on Anthropic's servers, so no hook reaches this Mac.
/// Instead the Loop skill writes one small file, `loop-status.json`, to a private GitHub repo,
/// and this reads it once a minute through `gh`, which holds its own GitHub login. Nothing of
/// Claude's is read, and no login is held here.
///
/// The repo is named by `defaults write com.woodwerd.corsairctrl loopRepo owner/name`, never in
/// code. With no repo named, no `gh`, or a public repo, there are simply no Loop cards.
///
/// Set names are held in memory only. They are never written to disk or to the log.
final class LoopStatus {
    struct Item {
        let id, name, area, round, state, note, link: String
        let open, ask: Int
        let at: Double
    }

    private(set) var items: [Item] = []                 // main thread
    var onChange: (() -> Void)?                         // called on the main thread

    private let work = DispatchQueue(label: "com.woodwerd.corsairctrl.loop", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var etag = ""                               // work queue, as are the rest
    private var etagRepo = ""
    private var all: [Item] = []
    private var privateRepo = ""
    private var privateAt = 0.0
    private var shown = "-"
    private var said = ""

    private static let file = "loop-status.json"
    private static let states: Set<String> = ["working", "ready", "ask", "finished"]
    private static let gh = ["/opt/homebrew/bin/gh", "/usr/local/bin/gh"]
        .first { FileManager.default.isExecutableFile(atPath: $0) }

    /// The repo from the preference, only if it reads as owner/name.
    static var repo: String? {
        guard let r = UserDefaults.standard.string(forKey: "loopRepo"),
              r.range(of: "^[A-Za-z0-9_.-]{1,64}/[A-Za-z0-9_.-]{1,100}$", options: .regularExpression) != nil else { return nil }
        return r
    }

    func start() {
        let t = DispatchSource.makeTimerSource(queue: work)
        t.schedule(deadline: .now() + 2, repeating: 60, leeway: .seconds(5))
        t.setEventHandler { [weak self] in self?.check() }
        t.resume()
        timer = t
    }

    func link(for id: String) -> URL? {
        guard let s = items.first(where: { $0.id == id })?.link, !s.isEmpty else { return nil }
        return URL(string: s)
    }

    // MARK: Work queue

    private func say(_ line: String) {
        if line != said { said = line; Log.write("[loop] \(line)") }
    }

    private func check() {
        guard let repo = LoopStatus.repo else { all = []; etag = ""; publish(); say("off: no repo named"); return }
        guard let gh = LoopStatus.gh else { all = []; publish(); say("off: gh is not installed"); return }
        let now = Date().timeIntervalSince1970

        // A public repo is refused outright. Checked for each repo, and again every hour.
        if privateRepo != repo || now - privateAt > 3600 {
            let r = LoopStatus.run(gh, ["api", "repos/\(repo)", "--jq", ".private"])
            let answer = String(decoding: r.out, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            guard r.ok, answer == "true" else {
                privateRepo = ""; all = []; etag = ""; publish()
                say(answer == "false" ? "off: the status repo is public" : "off: could not reach the status repo")
                return
            }
            privateRepo = repo; privateAt = now
        }
        if etagRepo != repo { etag = ""; etagRepo = repo }

        // Ask only whether the file has changed; an unchanged file costs nothing against GitHub's limit.
        var args = ["api", "-i", "repos/\(repo)/contents/\(LoopStatus.file)", "-H", "Accept: application/vnd.github.raw"]
        if !etag.isEmpty { args += ["-H", "If-None-Match: \(etag)"] }
        let r = LoopStatus.run(gh, args)
        let text = String(decoding: r.out, as: UTF8.self)
        let cut = text.range(of: "\r\n\r\n") ?? text.range(of: "\n\n")
        let head = cut.map { String(text[..<$0.lowerBound]) } ?? text
        let body = cut.map { String(text[$0.upperBound...]) } ?? ""
        let status = head.split(separator: " ").dropFirst().first.flatMap { Int($0) } ?? 0

        switch status {
        case 304: break
        case 200:
            guard let parsed = LoopStatus.parse(body) else { say("off: the status file could not be read"); return }
            all = parsed
            for line in head.split(whereSeparator: \.isNewline) where line.lowercased().hasPrefix("etag:") {
                etag = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            }
        default:
            say("off: could not fetch the status file (\(status == 0 ? "no answer" : "HTTP \(status)"))")
            return
        }
        publish()
    }

    /// Hands the current list to the main thread when it differs from what is showing.
    /// A finished review drops off a day after it finished, with or without a new file.
    private func publish() {
        let now = Date().timeIntervalSince1970
        let list = all.filter { !($0.state == "finished" && now - $0.at > 86400) }
        let key = list.map { "\($0.id)|\($0.state)|\($0.name)|\($0.area)|\($0.round)|\($0.note)|\($0.open)|\($0.ask)|\($0.at)" }.joined(separator: "\n")
        guard key != shown else { return }
        shown = key
        if LoopStatus.repo != nil, !all.isEmpty || said.hasPrefix("off") == false {
            let waiting = list.filter { $0.state == "ready" || $0.state == "ask" }.count
            say("\(list.count) \(list.count == 1 ? "review" : "reviews"), \(waiting) waiting on you")
        }
        DispatchQueue.main.async { [weak self] in
            self?.items = list
            self?.onChange?()
        }
    }

    /// Takes only the fields the card uses, with every text cut to length. Anything else in the file is ignored.
    private static func parse(_ body: String) -> [Item]? {
        guard let j = (try? JSONSerialization.jsonObject(with: Data(body.utf8))) as? [String: Any],
              let sets = j["sets"] as? [[String: Any]] else { return nil }
        func text(_ v: Any?, _ n: Int) -> String {
            String(((v as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\n", with: " ").prefix(n))
        }
        func count(_ v: Any?) -> Int { min(999, max(0, (v as? NSNumber)?.intValue ?? 0)) }
        var out: [Item] = []
        for s in sets.prefix(24) {
            let id = text(s["id"], 64), state = text(s["state"], 16)
            guard !id.isEmpty, states.contains(state), !out.contains(where: { $0.id == id }) else { continue }
            // Only a link to the Loop page on claude.ai is ever opened.
            var link = text(s["link"], 300)
            if !link.hasPrefix("https://claude.ai/") || URL(string: link) == nil { link = "" }
            out.append(Item(id: id, name: text(s["name"], 80), area: text(s["area"], 40), round: text(s["round"], 24),
                            state: state, note: text(s["note"], 120), link: link,
                            open: count(s["open"]), ask: count(s["ask"]),
                            at: (s["at"] as? NSNumber)?.doubleValue ?? Date().timeIntervalSince1970))
        }
        return out
    }

    /// Runs `gh` and gives up after twenty seconds, so a stuck network never piles up processes.
    private static func run(_ gh: String, _ arguments: [String]) -> (ok: Bool, out: Data) {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: gh)
        p.arguments = arguments
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        var env = ProcessInfo.processInfo.environment
        env["GH_PROMPT_DISABLED"] = "1"
        env["NO_COLOR"] = "1"
        p.environment = env
        do { try p.run() } catch { return (false, Data()) }
        let stop = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 20, execute: stop)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        stop.cancel()
        return (p.terminationStatus == 0, data)
    }
}
