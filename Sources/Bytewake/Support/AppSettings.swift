import Foundation
import ServiceManagement

enum MenuBarStyle: String, CaseIterable, Identifiable {
    case both = "Down + Up", down = "Down only", compact = "Compact"
    var id: String { rawValue }
}

@MainActor
final class AppSettings: ObservableObject {
    @Published var useBits: Bool { didSet { UserDefaults.standard.set(useBits, forKey: "useBits"); Format.useBits = useBits } }
    @Published var style: MenuBarStyle { didSet { UserDefaults.standard.set(style.rawValue, forKey: "menuStyle") } }
    @Published var speedScale: Int { didSet { UserDefaults.standard.set(speedScale, forKey: "speedScale"); Format.speedScale = speedScale } }
    @Published var usageScale: Int { didSet { UserDefaults.standard.set(usageScale, forKey: "usageScale"); Format.usageScale = usageScale } }
    @Published var base1024: Bool { didSet { UserDefaults.standard.set(base1024, forKey: "base1024"); Format.base1024 = base1024 } }
    @Published var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue else { return }
            do {
                if launchAtLogin { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch { launchAtLogin = oldValue }
        }
    }

    init() {
        let d = UserDefaults.standard
        useBits = d.bool(forKey: "useBits")
        style = MenuBarStyle(rawValue: d.string(forKey: "menuStyle") ?? "") ?? .both
        speedScale = (d.object(forKey: "speedScale") as? Int).flatMap { [-1, 1, 2, 3].contains($0) ? $0 : nil } ?? -1
        usageScale = (d.object(forKey: "usageScale") as? Int).flatMap { [-1, 2, 3, 4].contains($0) ? $0 : nil } ?? -1
        base1024 = d.bool(forKey: "base1024")
        launchAtLogin = SMAppService.mainApp.status == .enabled
        Format.useBits = useBits
        Format.speedScale = speedScale
        Format.usageScale = usageScale
        Format.base1024 = base1024
    }

    func menuBarText(down: Double, up: Double) -> String {
        let d = Format.speed(down), u = Format.speed(up)
        switch style {
        case .both: return "↓ \(d.0) \(d.1)  ↑ \(u.0) \(u.1)"
        case .down: return "↓ \(d.0) \(d.1)"
        case .compact: return "↓\(d.0)  ↑\(u.0)"
        }
    }
}
