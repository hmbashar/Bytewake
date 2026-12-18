import AppKit
import Foundation

struct UsageBucket: Codable, Equatable {
    var rx: UInt64 = 0
    var tx: UInt64 = 0
    var total: UInt64 { rx &+ tx }
}

struct UsageSummary: Equatable {
    var today = UsageBucket()
    var week = UsageBucket()
    var month = UsageBucket()
}

/// Persists traffic in hourly buckets keyed "yyyy-MM-dd'T'HH" (local time).
@MainActor
final class UsageStore: ObservableObject {
    @Published private(set) var summary = UsageSummary()
    private(set) var buckets: [String: UsageBucket] = [:]

    private let fileURL: URL
    private var dirty = false
    private var lastRefresh = Date.distantPast
    private var saveTimer: Timer?
    private let hourFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH"
        return f
    }()

    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Bytewake", isDirectory: true)
        SecureFiles.prepare(directory: base)
        fileURL = base.appendingPathComponent("usage.json")
        load()
        refreshSummary()
        let t = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.save() }
        }
        RunLoop.main.add(t, forMode: .common)
        saveTimer = t
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.save() }
        }
    }

    func record(rx: UInt64, tx: UInt64, at date: Date = Date()) {
        guard rx > 0 || tx > 0 else { return }
        let key = hourFmt.string(from: date)
        var b = buckets[key] ?? UsageBucket()
        b.rx &+= rx
        b.tx &+= tx
        buckets[key] = b
        dirty = true
        // The summary walks all buckets; refresh at most every 2 s.
        if date.timeIntervalSince(lastRefresh) >= 2 { lastRefresh = date; refreshSummary(now: date) }
    }

    /// Sum of buckets whose day key (yyyy-MM-dd) is in the given range.
    func total(from start: Date, to end: Date) -> UsageBucket {
        let s = String(hourFmt.string(from: start).prefix(10))
        let e = String(hourFmt.string(from: end).prefix(10))
        var out = UsageBucket()
        for (k, v) in buckets {
            let day = String(k.prefix(10))
            if day >= s && day <= e { out.rx &+= v.rx; out.tx &+= v.tx }
        }
        return out
    }

    func refreshSummary(now: Date = Date()) {
        let cal = Calendar.current
        let weekStart = cal.date(byAdding: .day, value: -6, to: now) ?? now
        let monthStart = cal.dateInterval(of: .month, for: now)?.start ?? now
        summary = UsageSummary(today: total(from: now, to: now),
                               week: total(from: weekStart, to: now),
                               month: total(from: monthStart, to: now))
    }

    struct DayUsage: Identifiable {
        let day: Int
        let key: String
        var bucket: UsageBucket
        var id: Int { day }
    }

    /// One entry per day of the month containing `month` (zeros for days without traffic).
    func dailyUsage(in month: Date) -> [DayUsage] {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        let prefix = String(hourFmt.string(from: month).prefix(8))
        return (1...days).map { d in
            let key = prefix + String(format: "%02d", d)
            var b = UsageBucket()
            for h in 0..<24 {
                if let v = buckets[key + "T" + String(format: "%02d", h)] { b.rx &+= v.rx; b.tx &+= v.tx }
            }
            return DayUsage(day: d, key: key, bucket: b)
        }
    }

    func hourlyUsage(day key: String) -> [UsageBucket] {
        (0..<24).map { buckets[key + "T" + String(format: "%02d", $0)] ?? UsageBucket() }
    }

    var earliestMonth: Date? {
        guard let k = buckets.keys.min() else { return nil }
        return hourFmt.date(from: k)
    }

    func csv(for month: Date) -> String {
        var out = "date,download_bytes,upload_bytes,total_bytes\n"
        for d in dailyUsage(in: month) {
            out += "\(d.key),\(d.bucket.rx),\(d.bucket.tx),\(d.bucket.total)\n"
        }
        return out
    }

    func save() {
        guard dirty, let data = try? JSONEncoder().encode(buckets) else { return }
        SecureFiles.write(data, to: fileURL)
        dirty = false
    }

    private func load() {
        guard let data = SecureFiles.read(fileURL),
              let decoded = try? JSONDecoder().decode([String: UsageBucket].self, from: data) else { return }
        buckets = decoded
    }
}
