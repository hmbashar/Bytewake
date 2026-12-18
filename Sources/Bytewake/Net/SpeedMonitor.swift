import Foundation
import SwiftUI

struct SpeedSample: Identifiable {
    let id: Int
    var down: Double   // bytes/sec
    var up: Double
}

struct InterfaceInfo: Identifiable {
    let name: String
    let kind: InterfaceKind
    var down: Double
    var up: Double
    var enabled: Bool
    var id: String { name }
}

@MainActor
final class SpeedMonitor: ObservableObject {
    static let historyLength = 60

    @Published private(set) var down: Double = 0
    @Published private(set) var up: Double = 0
    @Published private(set) var history: [SpeedSample] = []
    @Published private(set) var peakDown: Double = 0
    @Published private(set) var peakUp: Double = 0
    @Published private(set) var sessionDown: UInt64 = 0
    @Published private(set) var sessionUp: UInt64 = 0

    @Published private(set) var interfaces: [InterfaceInfo] = []
    let usage: UsageStore
    private var lastPer: [String: NetTotals]
    private var kinds: [String: InterfaceKind] = InterfaceKind.map()
    private var kindsStamp = Date()
    private var disabled: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "disabledIfaces") ?? [])
    private var lastTime: Date
    private var tick = 0
    private var timer: Timer?

    init(usage: UsageStore) {
        self.usage = usage
        NettopCounters.shared.setExcluded(disabled)
        if NettopCounters.shared.isAvailable { NettopCounters.shared.start() }
        lastPer = Self.readCounters()
        lastTime = Date()
        history = (0..<Self.historyLength).map { SpeedSample(id: $0 - Self.historyLength, down: 0, up: 0) }
        start()
    }

    private func start() {
        if NettopCounters.shared.isAvailable {
            // Driven by the nettop poller: one sample per completed poll.
            NettopCounters.shared.setTickHandler { [weak self] in
                DispatchQueue.main.async { MainActor.assumeIsolated { self?.sample() } }
            }
        } else {
            let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.sample() }
            }
            t.tolerance = 0.1
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    /// nettop-derived counters (reliable); falls back to interface counters if nettop is missing.
    private static func readCounters() -> [String: NetTotals] {
        NettopCounters.shared.isAvailable ? NettopCounters.shared.readAll() : InterfaceCounters.readAll()
    }

    func toggle(_ name: String) {
        if disabled.contains(name) { disabled.remove(name) } else { disabled.insert(name) }
        UserDefaults.standard.set(Array(disabled), forKey: "disabledIfaces")
        NettopCounters.shared.setExcluded(disabled)
        if let i = interfaces.firstIndex(where: { $0.name == name }) { interfaces[i].enabled.toggle() }
    }

    private func sample() {
        let now = Date()
        if now.timeIntervalSince(kindsStamp) > 30 { kinds = InterfaceKind.map(); kindsStamp = now }
        let cur = Self.readCounters()
        let dt = max(now.timeIntervalSince(lastTime), 0.001)
        lastTime = now

        var dRx: UInt64 = 0, dTx: UInt64 = 0
        var infos: [InterfaceInfo] = []
        for (name, c) in cur {
            let prev = lastPer[name] ?? c
            // A counter that goes backwards (interface reset) is treated as zero traffic.
            let r = c.rx >= prev.rx ? c.rx - prev.rx : 0
            let t = c.tx >= prev.tx ? c.tx - prev.tx : 0
            let on = !disabled.contains(name)
            if on { dRx &+= r; dTx &+= t }
            if c.rx &+ c.tx > 0 {
                infos.append(InterfaceInfo(name: name, kind: InterfaceKind.kind(for: name, in: kinds),
                                           down: Double(r) / dt, up: Double(t) / dt, enabled: on))
            }
        }
        lastPer = cur
        interfaces = infos.sorted { $0.name < $1.name }

        let d = Double(dRx) / dt
        let u = Double(dTx) / dt
        down = d
        up = u
        peakDown = max(peakDown, d)
        peakUp = max(peakUp, u)
        sessionDown &+= dRx
        sessionUp &+= dTx
        usage.record(rx: dRx, tx: dTx, at: now)

        tick += 1
        history.append(SpeedSample(id: tick, down: d, up: u))
        if history.count > Self.historyLength { history.removeFirst(history.count - Self.historyLength) }
    }
}
