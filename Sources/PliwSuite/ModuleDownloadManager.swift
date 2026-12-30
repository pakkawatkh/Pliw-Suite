import AppKit
import Foundation
import PliwSuiteCore

@MainActor
final class ModuleDownloadManager: ObservableObject {
    @Published private(set) var manifest: [PliwFeatureID: ModulePackInfo] = [:]
    @Published private(set) var states: [PliwFeatureID: ModuleInstallState] = [:]
    @Published private(set) var isCheckingUpdates = false
    @Published private(set) var checkStatusText: String?

    let modulesDirectory: URL
    private let fileManager = FileManager.default
    private var activeTasks: [PliwFeatureID: Task<Void, Never>] = [:]
    private var iconThumbnailCache: [PliwFeatureID: NSImage] = [:]

    /// Local dev feed directory (checked first) and remote fallback URL.
    private let manifestSourceURL: URL

    init(modulesDirectory: URL? = nil, manifestSourceURL: URL? = nil) {
        if let dir = modulesDirectory {
            self.modulesDirectory = dir
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.modulesDirectory = appSupport.appendingPathComponent("PliwSuite/Modules", isDirectory: true)
        }

        if let explicit = manifestSourceURL {
            self.manifestSourceURL = explicit
        } else if let envPath = ProcessInfo.processInfo.environment["PLIW_SUITE_MODULES_URL"],
                  let url = URL(string: envPath) {
            self.manifestSourceURL = url
        } else if let bundledPath = Bundle.main.object(forInfoDictionaryKey: "PliwSuiteModulesManifestURL") as? String,
                  let url = URL(string: bundledPath) {
            self.manifestSourceURL = url
        } else {
            self.manifestSourceURL = URL(string: "https://github.com/pakkawatkh/Pliw-Suite/releases/latest/download/manifest.json")!
        }

        try? fileManager.createDirectory(at: self.modulesDirectory, withIntermediateDirectories: true)
        refreshInstalledStates()
    }

    func bundleURL(for feature: PliwFeatureID) -> URL {
        modulesDirectory.appendingPathComponent("\(feature.rawValue).bundle", isDirectory: true)
    }

    func isInstalled(_ feature: PliwFeatureID) -> Bool {
        fileManager.fileExists(atPath: bundleURL(for: feature).path)
    }

    func installedIcon(for feature: PliwFeatureID) -> NSImage? {
        if let cached = iconThumbnailCache[feature] {
            return cached
        }
        let iconURL = bundleURL(for: feature)
            .appendingPathComponent("Contents/Resources/AppIcon.icns")
        guard fileManager.fileExists(atPath: iconURL.path),
              let full = NSImage(contentsOf: iconURL) else { return nil }
        // Downscale once to 56x56 (28pt @2x) instead of keeping 1024x1024 bitmaps in CoreUI cache
        let targetSize = NSSize(width: 56, height: 56)
        let thumb = NSImage(size: targetSize)
        thumb.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        full.draw(in: NSRect(origin: .zero, size: targetSize), from: .zero, operation: .copy, fraction: 1.0)
        thumb.unlockFocus()
        iconThumbnailCache[feature] = thumb
        return thumb
    }

    func installedSizeBytes(for feature: PliwFeatureID) -> Int64 {
        let url = bundleURL(for: feature)
        guard fileManager.fileExists(atPath: url.path) else { return 0 }
        return Self.directorySizeBytes(at: url)
    }

    func formattedInstalledSize(for feature: PliwFeatureID) -> String {
        Self.formatBytes(installedSizeBytes(for: feature))
    }

    func totalInstalledSizeFormatted() -> String {
        let total = PliwFeatureID.allCases.reduce(Int64(0)) { $0 + installedSizeBytes(for: $1) }
        return Self.formatBytes(total)
    }

    private static func directorySizeBytes(at url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
               values.isRegularFile == true,
               let size = values.fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 MB" }
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb >= 1.0 {
            return String(format: "%.1f MB", mb)
        }
        let kb = max(1, Int((Double(bytes) / 1024.0).rounded()))
        return "\(kb) KB"
    }

    func state(for feature: PliwFeatureID) -> ModuleInstallState {
        states[feature] ?? (isInstalled(feature) ? .installed : .notInstalled)
    }

    func packInfo(for feature: PliwFeatureID) -> ModulePackInfo? {
        manifest[feature]
    }

    func refreshInstalledStates() {
        for feature in PliwFeatureID.allCases {
            if case .downloading = states[feature] {
                continue
            }
            states[feature] = isInstalled(feature) ? .installed : .notInstalled
        }
    }

    func installedVersion(for feature: PliwFeatureID) -> String? {
        let plistURL = bundleURL(for: feature).appendingPathComponent("Contents/Info.plist")
        guard let dict = NSDictionary(contentsOf: plistURL),
              let ver = dict["CFBundleShortVersionString"] as? String else {
            return nil
        }
        return ver
    }

    func hasUpdate(for feature: PliwFeatureID) -> Bool {
        guard let local = installedVersion(for: feature),
              let remote = manifest[feature]?.version else {
            return false
        }
        return ModuleVersionComparator.isNewer(remote, than: local)
    }

    func checkForUpdatesManually(lang: SuiteLanguage) async {
        guard !isCheckingUpdates else { return }
        isCheckingUpdates = true
        checkStatusText = nil
        let ok = await loadManifest()
        isCheckingUpdates = false

        guard ok else {
            checkStatusText = SuiteL10n.t("เช็กไม่สำเร็จ", "Check failed", lang: lang)
            return
        }
        let updates = PliwFeatureID.allCases.filter { hasUpdate(for: $0) }.count
        if updates > 0 {
            checkStatusText = SuiteL10n.t("มีอัปเดต \(updates) รายการ", "\(updates) update(s) available", lang: lang)
        } else {
            checkStatusText = SuiteL10n.t("ล่าสุดทุกตัวแล้ว", "All up to date", lang: lang)
        }
    }

    @discardableResult
    func loadManifest() async -> Bool {
        do {
            let data: Data
            if manifestSourceURL.isFileURL {
                data = try Data(contentsOf: manifestSourceURL)
            } else {
                var request = URLRequest(url: manifestSourceURL)
                request.cachePolicy = .reloadIgnoringLocalCacheData
                let (fetched, _) = try await URLSession.shared.data(for: request)
                data = fetched
            }
            let decoded = try JSONDecoder().decode(ModulePackManifest.self, from: data)
            var map: [PliwFeatureID: ModulePackInfo] = [:]
            for item in decoded.modules {
                if let fid = PliwFeatureID(rawValue: item.id) {
                    map[fid] = item
                }
            }
            self.manifest = map
            return true
        } catch {
            return false
        }
    }

    func downloadModule(_ feature: PliwFeatureID, onInstalled: (@MainActor () -> Void)? = nil) {
        if case .downloading = state(for: feature) { return }
        states[feature] = .downloading(progress: 0.05)

        let task = Task { [weak self] in
            guard let self else { return }
            if self.manifest[feature] == nil {
                _ = await self.loadManifest()
            }
            guard let info = self.manifest[feature] else {
                self.states[feature] = .failed("Manifest not found")
                return
            }

            do {
                let sourceURL = self.resolveDownloadURL(for: info)
                let tmpZip = FileManager.default.temporaryDirectory
                    .appendingPathComponent("pliw-module-\(feature.rawValue)-\(UUID().uuidString).zip")
                defer { try? FileManager.default.removeItem(at: tmpZip) }

                if sourceURL.isFileURL {
                    try FileManager.default.copyItem(at: sourceURL, to: tmpZip)
                    self.states[feature] = .downloading(progress: 0.65)
                } else {
                    let (downloadedURL, _) = try await URLSession.shared.download(from: sourceURL)
                    try FileManager.default.moveItem(at: downloadedURL, to: tmpZip)
                    self.states[feature] = .downloading(progress: 0.65)
                }

                try Task.checkCancellation()

                // Verify SHA-256
                let actualHash = try ModuleIntegrity.sha256Hex(of: tmpZip)
                guard actualHash.lowercased() == info.sha256.lowercased() else {
                    throw NSError(
                        domain: "PliwSuite",
                        code: 1001,
                        userInfo: [NSLocalizedDescriptionKey: "Checksum mismatch"]
                    )
                }
                self.states[feature] = .downloading(progress: 0.85)

                // Unzip into staging directory then move atomically into Modules/
                let stageDir = FileManager.default.temporaryDirectory
                    .appendingPathComponent("pliw-stage-\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)
                defer { try? FileManager.default.removeItem(at: stageDir) }

                try await Self.runProcess("/usr/bin/ditto", arguments: ["-x", "-k", tmpZip.path, stageDir.path])

                let extractedBundle = stageDir.appendingPathComponent("\(feature.rawValue).bundle")
                guard FileManager.default.fileExists(atPath: extractedBundle.path) else {
                    throw NSError(
                        domain: "PliwSuite",
                        code: 1002,
                        userInfo: [NSLocalizedDescriptionKey: "Bundle missing in archive"]
                    )
                }

                // Strip quarantine if any
                _ = try? await Self.runProcess("/usr/bin/xattr", arguments: ["-dr", "com.apple.quarantine", extractedBundle.path])

                let destBundle = self.bundleURL(for: feature)
                try FileManager.default.createDirectory(at: self.modulesDirectory, withIntermediateDirectories: true)
                if FileManager.default.fileExists(atPath: destBundle.path) {
                    try FileManager.default.removeItem(at: destBundle)
                }
                try FileManager.default.moveItem(at: extractedBundle, to: destBundle)

                self.states[feature] = .installed
                self.activeTasks[feature] = nil
                onInstalled?()
            } catch is CancellationError {
                self.states[feature] = self.isInstalled(feature) ? .installed : .notInstalled
                self.activeTasks[feature] = nil
            } catch {
                self.states[feature] = .failed(error.localizedDescription)
                self.activeTasks[feature] = nil
            }
        }
        activeTasks[feature] = task
    }

    func cancelDownload(_ feature: PliwFeatureID) {
        activeTasks[feature]?.cancel()
        activeTasks[feature] = nil
        states[feature] = isInstalled(feature) ? .installed : .notInstalled
    }

    func deleteModule(_ feature: PliwFeatureID) {
        cancelDownload(feature)
        iconThumbnailCache.removeValue(forKey: feature)
        let url = bundleURL(for: feature)
        if fileManager.fileExists(atPath: url.path) {
            try? fileManager.removeItem(at: url)
        }
        states[feature] = .notInstalled
    }

    private func resolveDownloadURL(for info: ModulePackInfo) -> URL {
        if let explicit = info.downloadURL, let url = URL(string: explicit), url.scheme != nil {
            return url
        }
        return manifestSourceURL.deletingLastPathComponent().appendingPathComponent(info.filename)
    }

    private static func runProcess(_ launchPath: String, arguments: [String]) async throws {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: launchPath)
                proc.arguments = arguments
                do {
                    try proc.run()
                    proc.waitUntilExit()
                    if proc.terminationStatus == 0 {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: NSError(
                            domain: "PliwSuite",
                            code: Int(proc.terminationStatus),
                            userInfo: [NSLocalizedDescriptionKey: "Process \(launchPath) exited with \(proc.terminationStatus)"]
                        ))
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
