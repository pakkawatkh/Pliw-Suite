import CryptoKit
import Foundation

public struct ModulePackManifest: Codable, Sendable {
    public let schemaVersion: Int
    public let modules: [ModulePackInfo]

    public init(schemaVersion: Int = 1, modules: [ModulePackInfo]) {
        self.schemaVersion = schemaVersion
        self.modules = modules
    }
}

public struct ModulePackInfo: Codable, Identifiable, Sendable {
    public let id: String
    public let version: String
    public let sizeBytes: Int64
    public let sha256: String
    public let filename: String
    public let downloadURL: String?

    public init(
        id: String,
        version: String,
        sizeBytes: Int64,
        sha256: String,
        filename: String,
        downloadURL: String? = nil
    ) {
        self.id = id
        self.version = version
        self.sizeBytes = sizeBytes
        self.sha256 = sha256
        self.filename = filename
        self.downloadURL = downloadURL
    }

    public var formattedSize: String {
        let mb = Double(sizeBytes) / (1024.0 * 1024.0)
        if mb >= 1.0 {
            return String(format: "%.1f MB", mb)
        }
        let kb = max(1, Int((Double(sizeBytes) / 1024.0).rounded()))
        return "\(kb) KB"
    }
}

public enum ModuleInstallState: Equatable, Sendable {
    case notInstalled
    case downloading(progress: Double)
    case installed
    case failed(String)
}

public enum ModuleIntegrity {
    public static func sha256Hex(of fileURL: URL) throws -> String {
        let data = try Data(contentsOf: fileURL, options: .mappedIfSafe)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

public enum ModuleVersionComparator {
    public static func isNewer(_ remote: String, than local: String) -> Bool {
        let r = parse(remote)
        let l = parse(local)
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv {
                return rv > lv
            }
        }
        return false
    }

    private static func parse(_ raw: String) -> [Int] {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            .split(separator: ".")
            .map { Int($0.prefix(while: { $0.isNumber })) ?? 0 }
    }
}
