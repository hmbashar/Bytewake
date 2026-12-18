import Combine
import Foundation
import UserNotifications

/// Monthly data cap (in GB, decimal) with threshold notifications at 80% and 100%.
@MainActor
final class BudgetStore: ObservableObject {
    @Published var capGB: Int { didSet { defaults.set(capGB, forKey: "capGB"); recheck() } }
    @Published private(set) var used: UInt64 = 0

    private let defaults = UserDefaults.standard
    private var bag = Set<AnyCancellable>()

    var capBytes: UInt64 { UInt64(max(capGB, 0)) * 1_000_000_000 }
    var fraction: Double { capGB > 0 ? Double(used) / Double(capBytes) : 0 }

    init(usage: UsageStore) {
        capGB = UserDefaults.standard.integer(forKey: "capGB")
        used = usage.summary.month.total
        usage.$summary
            .map { $0.month.total }
            .removeDuplicates()
            .sink { [weak self] v in self?.used = v; self?.recheck() }
            .store(in: &bag)
    }

    func adjust(by delta: Int) {
        let next = max(0, capGB + delta)
        if capGB == 0 && next > 0 { requestPermission() }
        capGB = next
    }

    private func requestPermission() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func monthKey() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"; return f.string(from: Date())
    }

    private func recheck() {
        guard capGB > 0 else { return }
        for level in [80, 100] where fraction * 100 >= Double(level) {
            let key = "notified-\(monthKey())-\(level)-\(capGB)"
            if defaults.bool(forKey: key) { continue }
            defaults.set(true, forKey: key)
            notify(level: level)
        }
    }

    private func notify(level: Int) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let c = UNMutableNotificationContent()
        c.title = level >= 100 ? "Data cap reached" : "\(level)% of data cap used"
        c.body = "\(Format.total(used)) of \(capGB) GB used this month."
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }
}
