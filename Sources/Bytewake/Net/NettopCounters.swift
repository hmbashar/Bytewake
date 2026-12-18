import Foundation

/// Cumulative byte counters built from `nettop` (the kernel's NetworkStatistics), used because some
/// Macs never update the Wi-Fi receive counters (en1).
///
/// Performance: a continuously running `nettop` burns more than a CPU core, so instead a short-lived
/// one-shot `nettop -L 1` is run once per second per medium (a few ms of CPU each, no lingering child).
final class NettopCounters: @unchecked Sendable {
    static let shared = NettopCounters()
    static let executable = "/usr/bin/nettop"
    private static let mediums = ["wifi", "wired"]

    private let lock = NSLock()
    private let queue = DispatchQueue(label: "app.bytewake.nettop", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var busy = false
    private var cumulative: [String: NetTotals] = [:]
    private var excluded: Set<String> = []
    private var appSink: (([String: (UInt64, UInt64)]) -> Void)?
    private var tickHandler: (() -> Void)?
    private var prev: [String: [String: (UInt64, UInt64)]] = [:]
    private var baseline: Set<String> = []
    private var idleSkips: [String: Int] = [:]   // idle mediums (e.g. unplugged Ethernet) are polled less often

    /// Only run the system tool if it is the genuine, root-owned, non-writable binary.
    var isAvailable: Bool {
        guard let a = try? FileManager.default.attributesOfItem(atPath: Self.executable),
              (a[.ownerAccountID] as? NSNumber)?.intValue == 0,
              let perm = (a[.posixPermissions] as? NSNumber)?.intValue, perm & 0o022 == 0
        else { return false }
        return FileManager.default.isExecutableFile(atPath: Self.executable)
    }

    func setAppSink(_ sink: @escaping ([String: (UInt64, UInt64)]) -> Void) {
        lock.lock(); appSink = sink; lock.unlock()
    }

    /// Called (off the main thread) after every completed poll.
    func setTickHandler(_ h: @escaping () -> Void) {
        lock.lock(); tickHandler = h; lock.unlock()
    }

    /// Excluded mediums ("wifi"/"wired") are not counted anywhere.
    func setExcluded(_ names: Set<String>) {
        lock.lock(); excluded = names; lock.unlock()
    }

    func readAll() -> [String: NetTotals] {
        lock.lock(); defer { lock.unlock() }
        return cumulative
    }

    func start() {
        lock.lock(); defer { lock.unlock() }
        guard timer == nil else { return }
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: 1.0, leeway: .milliseconds(100))
        t.setEventHandler { [weak self] in self?.poll() }
        t.resume()
        timer = t
    }

    func stop() {
        lock.lock(); timer?.cancel(); timer = nil; lock.unlock()
    }

    private func poll() {
        lock.lock()
        if busy { lock.unlock(); return }
        busy = true
        lock.unlock()
        for medium in Self.mediums {
            lock.lock()
            let skip = idleSkips[medium] ?? 0
            if skip > 0 { idleSkips[medium] = skip - 1 }
            lock.unlock()
            if skip > 0 { continue }
            guard let out = Self.run(medium: medium) else { continue }
            let empty = !out.contains { $0.isNumber }
            lock.lock(); idleSkips[medium] = empty ? 4 : 0; lock.unlock()
            ingest(medium: medium, output: out)
        }
        lock.lock(); busy = false; let h = tickHandler; lock.unlock()
        h?()
    }

    private static func run(medium: String) -> String? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: executable)
        p.arguments = ["-P", "-L", "1", "-s", "1", "-t", medium, "-J", "bytes_in,bytes_out"]
        p.environment = ["PATH": "/usr/bin:/bin", "LANG": "C"]   // minimal, fixed environment
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        // Never let a hung child linger.
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 5) { if p.isRunning { p.terminate() } }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard data.count < 4_000_000 else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    private func ingest(medium: String, output: String) {
        var current: [String: (UInt64, UInt64)] = [:]
        for raw in output.split(whereSeparator: \.isNewline) {
            let f = raw.split(separator: ",", omittingEmptySubsequences: false)
            guard f.count >= 3, let rx = UInt64(f[f.count - 3]), let tx = UInt64(f[f.count - 2]) else { continue }
            current[f[0..<(f.count - 3)].joined(separator: ",")] = (rx, tx)
        }
        lock.lock()
        let previous = prev[medium] ?? [:]
        prev[medium] = current
        let isBaseline = !baseline.contains(medium)
        if isBaseline { baseline.insert(medium) }
        let skip = excluded.contains(medium)
        lock.unlock()
        guard !current.isEmpty, !isBaseline else { return }

        var rx: UInt64 = 0, tx: UInt64 = 0
        var apps: [String: (UInt64, UInt64)] = [:]
        for (k, v) in current {
            // Security-software network filters (e.g. ESET) re-send traffic already counted for the real app.
            if k.hasPrefix("com.eset") { continue }
            var dr = v.0, dt = v.1                     // process started since last sample
            if let p = previous[k] {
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
        lock.lock()
        var c = cumulative[medium] ?? NetTotals()
        c.rx &+= rx; c.tx &+= tx
        cumulative[medium] = c
        let sink = skip ? nil : appSink
        lock.unlock()
        if !apps.isEmpty { sink?(apps) }
    }

    /// "Google Chrome H.911" → "Google Chrome H" (drops the trailing pid).
    static func appName(_ key: String) -> String {
        guard let dot = key.lastIndex(of: "."), key[key.index(after: dot)...].allSatisfy(\.isNumber) else { return key }
        return String(key[..<dot])
    }
}
