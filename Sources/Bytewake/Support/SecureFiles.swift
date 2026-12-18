import Foundation

/// Private storage helpers: owner-only permissions and a size cap when reading.
enum SecureFiles {
    static let maxReadBytes = 20_000_000

    static func prepare(directory: URL) {
        let fm = FileManager.default
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true,
                                attributes: [.posixPermissions: 0o700])
        try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
    }

    static func write(_ data: Data, to url: URL) {
        guard (try? data.write(to: url, options: .atomic)) != nil else { return }
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    /// Returns nil for missing, oversized or symlinked files.
    static func read(_ url: URL) -> Data? {
        let fm = FileManager.default
        guard let a = try? fm.attributesOfItem(atPath: url.path),
              a[.type] as? FileAttributeType == .typeRegular,
              (a[.size] as? NSNumber)?.intValue ?? Int.max <= maxReadBytes else { return nil }
        return try? Data(contentsOf: url)
    }
}
