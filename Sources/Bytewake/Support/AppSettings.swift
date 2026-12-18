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
        launchAtLogin = SMAppService.mainApp.status == .enabled
        Format.useBits = useBits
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
