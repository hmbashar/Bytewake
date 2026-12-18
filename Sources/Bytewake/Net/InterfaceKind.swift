import Foundation
import SystemConfiguration

enum InterfaceKind: String {
    case wifi = "Wi-Fi", ethernet = "Ethernet", cellular = "Cellular", other = "Other"

    var symbol: String {
        switch self {
        case .wifi: return "wifi"
        case .ethernet: return "cable.connector"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .other: return "network"
        }
    }

    /// BSD name (en0, pdp_ip0…) → kind, from SystemConfiguration.
    static func map() -> [String: InterfaceKind] {
        var out: [String: InterfaceKind] = [:]
        let all = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] ?? []
        for i in all {
            guard let bsd = SCNetworkInterfaceGetBSDName(i) as String? else { continue }
            let type = SCNetworkInterfaceGetInterfaceType(i) as String? ?? ""
            if type == (kSCNetworkInterfaceTypeIEEE80211 as String) { out[bsd] = .wifi }
            else if type == (kSCNetworkInterfaceTypeEthernet as String) { out[bsd] = .ethernet }
            else if type == (kSCNetworkInterfaceTypeWWAN as String) { out[bsd] = .cellular }
            else { out[bsd] = .other }
        }
        return out
    }

    static func kind(for name: String, in map: [String: InterfaceKind]) -> InterfaceKind {
        if name == "wifi" { return .wifi }
        if name == "wired" { return .ethernet }
        if name.hasPrefix("pdp_ip") { return .cellular }
        return map[name] ?? .other
    }
}
