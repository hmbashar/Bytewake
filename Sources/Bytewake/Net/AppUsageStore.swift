import AppKit
import Foundation

struct AppUsage: Identifiable {
    let name: String
    var bucket: UsageBucket
    var id: String { name }
}

/// Per-app traffic per day ("yyyy-MM-dd" → app name → bytes), kept for 35 days.
@MainActor
final class AppUsageStore: ObservableObject {
    enum Range: String, CaseIterable { case today = "Today", week = "7 days", month = "Month" }

    @Published private(set) var top: [AppUsage] = []
    @Published var range: Range = .today { didSet { refresh() } }

    private var days: [String: [String: UsageBucket]] = [:]
    private var pending: [String: (UInt64, UInt64)] = [:]
    private let fileURL: URL
    private var dirty = false
    private let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    private var timers: [Timer] = []

    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Bytewake", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent("appusage.json")
        if let d = try? Data(contentsOf: fileURL),
           let v = try? JSONDecoder().decode([String: [String: UsageBucket]].self, from: d) { days = v }
        refresh()

        NettopCounters.shared.setAppSink { [weak self] apps in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.ingest(apps) } }
        }
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in Task { @MainActor in self?.flushPending() } }
        let s = Timer(timeInterval: 30, repeats: true) { [weak self] _ in Task { @MainActor in self?.save() } }
        RunLoop.main.add(t, forMode: .common); RunLoop.main.add(s, forMode: .common)
        timers = [t, s]
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.flushPending(); self?.save() }
        }
    }

    private func ingest(_ apps: [String: (UInt64, UInt64)]) {
        for (k, v) in apps {
            let o = pending[k] ?? (0, 0)
            pending[k] = (o.0 &+ v.0, o.1 &+ v.1)
        }
    }

    private func flushPending() {
        guard !pending.isEmpty else { return }
        let key = dayFmt.string(from: Date())
        var day = days[key] ?? [:]
        for (k, v) in pending {
            var b = day[k] ?? UsageBucket()
            b.rx &+= v.0; b.tx &+= v.1
            day[k] = b
        }
        days[key] = day
        pending = [:]
        dirty = true
        refresh()
    }

    func refresh() {
        let cal = Calendar.current
        let now = Date()
        let startKey: String
        switch range {
        case .today: startKey = dayFmt.string(from: now)
        case .week: startKey = dayFmt.string(from: cal.date(byAdding: .day, value: -6, to: now) ?? now)
        case .month: startKey = dayFmt.string(from: cal.dateInterval(of: .month, for: now)?.start ?? now)
        }
        var sum: [String: UsageBucket] = [:]
        for (k, apps) in days where k >= startKey {
            for (n, b) in apps {
                var s = sum[n] ?? UsageBucket()
                s.rx &+= b.rx; s.tx &+= b.tx
                sum[n] = s
            }
        }
        top = sum.map { AppUsage(name: $0.key, bucket: $0.value) }
            .sorted { $0.bucket.total > $1.bucket.total }
            .prefix(10).map { $0 }
    }

    func save() {
        guard dirty else { return }
        let cutoff = dayFmt.string(from: Calendar.current.date(byAdding: .day, value: -35, to: Date()) ?? Date())
        days = days.filter { $0.key >= cutoff }
        if let d = try? JSONEncoder().encode(days) { try? d.write(to: fileURL, options: .atomic); dirty = false }
    }
}
