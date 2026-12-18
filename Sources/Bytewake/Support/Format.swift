import Foundation

enum Format {
    // Display preferences, set from AppSettings (main thread). -1 = automatic unit.
    nonisolated(unsafe) static var useBits = false
    nonisolated(unsafe) static var speedScale = -1     // 1 = K, 2 = M, 3 = G
    nonisolated(unsafe) static var usageScale = -1     // 2 = MB, 3 = GB, 4 = TB
    nonisolated(unsafe) static var base1024 = false

    private static var base: Double { base1024 ? 1024 : 1000 }

    private static func scaled(_ value: Double, units: [String], fixed: Int) -> (String, String) {
        var x = max(value, 0)
        var i = 0
        if fixed >= 0 {
            i = min(fixed, units.count - 1)
            x /= pow(base, Double(i))
        } else {
            while x >= base && i < units.count - 1 { x /= base; i += 1 }
        }
        let s: String
        if i == 0 || x >= 100 { s = String(format: "%.0f", x) }
        else if x >= 10 { s = String(format: "%.1f", x) }
        else { s = String(format: "%.2f", x) }
        return (s, units[i])
    }

    /// Byte total split into number and unit, e.g. ("1.24", "GB").
    static func bytes(_ value: Double) -> (String, String) {
        scaled(value, units: ["B", "KB", "MB", "GB", "TB"], fixed: usageScale)
    }

    static func speed(_ bytesPerSec: Double) -> (String, String) {
        let (n, u) = useBits
            ? scaled(bytesPerSec * 8, units: ["b", "Kb", "Mb", "Gb", "Tb"], fixed: speedScale)
            : scaled(bytesPerSec, units: ["B", "KB", "MB", "GB", "TB"], fixed: speedScale)
        return (n, u + "/s")
    }

    static func speedString(_ bytesPerSec: Double) -> String {
        let (n, u) = speed(bytesPerSec)
        return "\(n) \(u)"
    }

    static func total(_ bytes: UInt64) -> String {
        let (n, u) = Self.bytes(Double(bytes))
        return "\(n) \(u)"
    }
}
