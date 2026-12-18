import Foundation

enum Format {
    nonisolated(unsafe) static var useBits = false

    /// Splits a byte value into a number string and unit, e.g. ("1.24", "MB").
    static func bytes(_ value: Double) -> (String, String) {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var v = max(value, 0)
        var i = 0
        while v >= 1000 && i < units.count - 1 { v /= 1000; i += 1 }
        let s: String
        if i == 0 { s = String(format: "%.0f", v) }
        else if v >= 100 { s = String(format: "%.0f", v) }
        else if v >= 10 { s = String(format: "%.1f", v) }
        else { s = String(format: "%.2f", v) }
        return (s, units[i])
    }

    static func speed(_ bytesPerSec: Double) -> (String, String) {
        if useBits {
            let units = ["b", "Kb", "Mb", "Gb"]
            var v = max(bytesPerSec, 0) * 8
            var i = 0
            while v >= 1000 && i < units.count - 1 { v /= 1000; i += 1 }
            let s = v >= 100 || i == 0 ? String(format: "%.0f", v) : v >= 10 ? String(format: "%.1f", v) : String(format: "%.2f", v)
            return (s, units[i] + "/s")
        }
        let (n, u) = bytes(bytesPerSec)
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
