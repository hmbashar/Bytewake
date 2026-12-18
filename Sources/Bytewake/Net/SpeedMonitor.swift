import Foundation
import SwiftUI

struct SpeedSample: Identifiable {
    let id: Int
    var down: Double   // bytes/sec
    var up: Double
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

    let usage: UsageStore
    private var last: NetTotals
    private var lastTime: Date
    private var tick = 0
    private var timer: Timer?

    init(usage: UsageStore) {
        self.usage = usage
        last = InterfaceCounters.read()
        lastTime = Date()
        history = (0..<Self.historyLength).map { SpeedSample(id: $0 - Self.historyLength, down: 0, up: 0) }
        start()
    }

    private func start() {
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sample() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func sample() {
        let now = Date()
        let cur = InterfaceCounters.read()
        let dt = max(now.timeIntervalSince(lastTime), 0.001)

        // A counter that goes backwards (interface reset) is treated as zero traffic.
        let dRx = cur.rx >= last.rx ? cur.rx - last.rx : 0
        let dTx = cur.tx >= last.tx ? cur.tx - last.tx : 0
        last = cur
        lastTime = now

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
