import Foundation

/// Cumulative byte counters built from `nettop` (the kernel's NetworkStatistics),
/// used because some Macs never update the rx counters of the Wi-Fi interface (en1).
/// One `nettop` per medium is run behind a pty (`script`) so output is line-buffered.
final class NettopCounters: @unchecked Sendable {
    static let shared = NettopCounters()

    private let lock = NSLock()
    private var cumulative: [String: NetTotals] = [:]
    private var streams: [Stream] = []
    private var started = false
    private var excluded: Set<String> = []
    private var appSink: (([String: (UInt64, UInt64)]) -> Void)?

    /// Receives per-app (rx, tx) deltas, about once per second, on a background queue.
    func setAppSink(_ sink: @escaping ([String: (UInt64, UInt64)]) -> Void) {
        lock.lock(); appSink = sink; lock.unlock()
    }

    /// Excluded mediums ("wifi"/"wired") are not counted anywhere.
    func setExcluded(_ names: Set<String>) {
        lock.lock(); excluded = names; lock.unlock()
    }

    /// Names are "wifi" and "wired" (nettop's own medium names).
    func start() {
        lock.lock(); defer { lock.unlock() }
        guard !started else { return }
        started = true
        for medium in ["wifi", "wired"] {
            let s = Stream(medium: medium) { [weak self] rx, tx, apps in self?.add(medium, rx, tx, apps) }
            s.run()
            streams.append(s)
        }
    }

    func stop() { streams.forEach { $0.stop() } }

    var isAvailable: Bool { FileManager.default.isExecutableFile(atPath: "/usr/bin/nettop") }

    func readAll() -> [String: NetTotals] {
        lock.lock(); defer { lock.unlock() }
        return cumulative
    }

    private func add(_ name: String, _ rx: UInt64, _ tx: UInt64, _ apps: [String: (UInt64, UInt64)]) {
        lock.lock()
        var c = cumulative[name] ?? NetTotals()
        c.rx &+= rx; c.tx &+= tx
        cumulative[name] = c
        let sink = excluded.contains(name) ? nil : appSink
        lock.unlock()
        if !apps.isEmpty { sink?(apps) }
    }

    private final class Stream: @unchecked Sendable {
        let medium: String
        let onDelta: (UInt64, UInt64, [String: (UInt64, UInt64)]) -> Void
        private var process: Process?
        private var pipe: Pipe?
        private var buffer = ""
        private var prev: [String: (UInt64, UInt64)] = [:]
        private var current: [String: (UInt64, UInt64)] = [:]
        private var haveBaseline = false
        private var stopped = false

        init(medium: String, onDelta: @escaping (UInt64, UInt64, [String: (UInt64, UInt64)]) -> Void) {
            self.medium = medium; self.onDelta = onDelta
        }

        func run() {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/script")
            p.arguments = ["-q", "/dev/null", "/usr/bin/nettop", "-P", "-L", "0", "-s", "1",
                           "-t", medium, "-J", "bytes_in,bytes_out"]
            let pipe = Pipe()
            self.pipe = pipe
            p.standardOutput = pipe
            p.standardInput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            p.terminationHandler = { [weak self] _ in
                guard let self, !self.stopped else { return }
                DispatchQueue.global().asyncAfter(deadline: .now() + 3) { self.run() }
            }
            pipe.fileHandleForReading.readabilityHandler = { [weak self] h in
                let d = h.availableData
                if d.isEmpty { h.readabilityHandler = nil; return }
                self?.consume(String(decoding: d, as: UTF8.self))
            }
            try? p.run()
            process = p
        }

        func stop() { stopped = true; process?.terminate() }

        /// "Google Chrome H.911" → "Google Chrome H" (drops the trailing pid).
        static func appName(_ key: String) -> String {
            guard let dot = key.lastIndex(of: "."), key[key.index(after: dot)...].allSatisfy(\.isNumber) else { return key }
            return String(key[..<dot])
        }

        private func consume(_ text: String) {
            // "\r\n" is a single Character in Swift, so split on unicode scalars instead.
            var scalars = String.UnicodeScalarView()
            scalars.append(contentsOf: (buffer + text).unicodeScalars)
            var line = String.UnicodeScalarView()
            var rest = String.UnicodeScalarView()
            var lines: [String] = []
            for u in scalars {
                if u == "\n" { lines.append(String(line).trimmingCharacters(in: .whitespacesAndNewlines)); line = .init() }
                else if u != "\r" { line.append(u) }
            }
            rest = line
            buffer = String(rest)
            lines.forEach(handle)
        }

        private func handle(_ line: String) {
            if line.hasPrefix(",bytes_in") { finishSample(); return }
            let f = line.split(separator: ",", omittingEmptySubsequences: false)
            guard f.count >= 3, let rx = UInt64(f[f.count - 3]), let tx = UInt64(f[f.count - 2]) else { return }
            current[f[0..<(f.count - 3)].joined(separator: ",")] = (rx, tx)
        }

        /// Called when the next sample's header arrives: the previous sample is complete.
        private func finishSample() {
            defer { prev = current; current = [:] }
            guard !current.isEmpty else { return }
            guard haveBaseline else { haveBaseline = true; return }
            var rx: UInt64 = 0, tx: UInt64 = 0
            var apps: [String: (UInt64, UInt64)] = [:]
            for (k, v) in current {
                // Security-software network filters (e.g. ESET) re-send traffic already counted for the real app.
                if k.hasPrefix("com.eset") { continue }
                var dr = v.0, dt = v.1               // process started since last sample
                if let p = prev[k] {
                    dr = v.0 >= p.0 ? v.0 - p.0 : 0
                    dt = v.1 >= p.1 ? v.1 - p.1 : 0
                }
                rx &+= dr; tx &+= dt
                if dr > 0 || dt > 0 {
                    let a = Self.appName(k)
                    let o = apps[a] ?? (0, 0)
                    apps[a] = (o.0 &+ dr, o.1 &+ dt)
                }
            }
            onDelta(rx, tx, apps)
        }
    }
}
