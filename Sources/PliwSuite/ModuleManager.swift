import AppKit
import Combine
import Darwin
import Foundation
import PliwSuiteCore
import PliwSuitePluginAPI

@MainActor
final class ModuleManager: ObservableObject {
    let config: SuiteConfig
    let downloader: ModuleDownloadManager

    // Dynamically loaded plugin instances (created only when installed + toggled ON)
    private var loadedBundles: [PliwFeatureID: Bundle] = [:]
    private var activePlugins: [PliwFeatureID: PliwModulePlugin] = [:]

    @Published private(set) var activeCount: Int = 0
    @Published private(set) var memoryMB: Double = 0
    @Published private(set) var lastLoadError: String?
    private var cancellables = Set<AnyCancellable>()

    init(config: SuiteConfig, downloader: ModuleDownloadManager? = nil) {
        self.config = config
        self.downloader = downloader ?? ModuleDownloadManager()

        config.$language
            .dropFirst()
            .sink { [weak self] lang in
                self?.syncLanguageToActiveModules(lang)
            }
            .store(in: &cancellables)
    }

    func startEnabledModules() {
        downloader.refreshInstalledStates()
        for feature in PliwFeatureID.allCases where config.isEnabled(feature) {
            if downloader.isInstalled(feature) {
                startModule(feature)
            } else {
                config.setEnabled(feature, false)
            }
        }
        refreshStats()
    }

    func setFeature(_ feature: PliwFeatureID, enabled: Bool) {
        if enabled {
            guard downloader.isInstalled(feature) else {
                config.setEnabled(feature, false)
                return
            }
            config.setEnabled(feature, true)
            startModule(feature)
        } else {
            config.setEnabled(feature, false)
            stopModule(feature)
        }
        refreshStats()
    }

    func deleteFeature(_ feature: PliwFeatureID, clearData: Bool = false) {
        config.setEnabled(feature, false)
        stopModule(feature)
        loadedBundles.removeValue(forKey: feature)
        downloader.deleteModule(feature)
        if clearData {
            clearModuleUserData(for: feature)
        }
        refreshStats()
    }

    func updateFeature(_ feature: PliwFeatureID) {
        let wasLoadedInMemory = (loadedBundles[feature] != nil)
        stopModule(feature)
        downloader.downloadModule(feature) { [weak self] in
            guard let self else { return }
            if wasLoadedInMemory {
                // Relaunch host so macOS loads the updated binary cleanly into memory
                self.relaunchSelf()
            } else if self.config.isEnabled(feature) {
                self.startModule(feature)
            }
            self.refreshStats()
        }
    }

    private func relaunchSelf() {
        let appURL = Bundle.main.bundleURL
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", "sleep 0.4 && open \"\(appURL.path)\""]
        try? proc.run()
        NSApp.terminate(nil)
    }

    private func clearModuleUserData(for feature: PliwFeatureID) {
        let defaults = UserDefaults.standard
        let allKeys = Array(defaults.dictionaryRepresentation().keys)
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first

        switch feature {
        case .monkeyTools:
            for key in allKeys where key.hasPrefix("app_") || key.hasPrefix("monkeyTools") {
                defaults.removeObject(forKey: key)
            }
            if let dir = appSupport?.appendingPathComponent("MonkeyTools", isDirectory: true) {
                try? FileManager.default.removeItem(at: dir)
            }
        case .pliwPad:
            let exactPadKeys: Set<String> = ["appLanguage", "isEnabled"]
            for key in allKeys where exactPadKeys.contains(key)
                || key.hasPrefix("pliwClick")
                || key.hasPrefix("edgeSlide")
                || key.hasPrefix("drawGesture")
                || key.hasPrefix("autoscroll")
                || key.hasPrefix("middleClick") {
                defaults.removeObject(forKey: key)
            }
        case .pliwFace:
            for key in allKeys where key.hasPrefix("com.local.pliw-face") || key.hasPrefix("pliwFace") {
                defaults.removeObject(forKey: key)
            }
            if let dir = appSupport?.appendingPathComponent("PliwFace", isDirectory: true) {
                try? FileManager.default.removeItem(at: dir)
            }
        case .pliwMix:
            for key in allKeys where key.hasPrefix("pliw_mix.") || key.hasPrefix("pliwMix") {
                defaults.removeObject(forKey: key)
            }
        case .pliwNotch:
            for key in allKeys where key.hasPrefix("pliwNotch.") {
                defaults.removeObject(forKey: key)
            }
        }
    }

    func stopAllModules() {
        for feature in PliwFeatureID.allCases {
            stopModule(feature)
        }
        refreshStats()
    }

    func openSettings(for feature: PliwFeatureID) {
        guard downloader.isInstalled(feature) else { return }
        if !config.isEnabled(feature) {
            setFeature(feature, enabled: true)
        }
        activePlugins[feature]?.openSettings()
    }

    func refreshStats() {
        activeCount = activePlugins.count
        memoryMB = Self.currentMemoryFootprintMB()
    }

    private func syncLanguageToActiveModules(_ lang: SuiteLanguage) {
        let code = lang.rawValue
        for plugin in activePlugins.values {
            plugin.setLanguageCode(code)
        }
    }

    private func startModule(_ feature: PliwFeatureID) {
        lastLoadError = nil
        if let existing = activePlugins[feature] {
            existing.setLanguageCode(config.language.rawValue)
            existing.start()
            return
        }

        guard let plugin = instantiatePlugin(for: feature) else {
            config.setEnabled(feature, false)
            return
        }
        activePlugins[feature] = plugin
        plugin.setLanguageCode(config.language.rawValue)
        plugin.start()
    }

    private func stopModule(_ feature: PliwFeatureID) {
        activePlugins[feature]?.stop()
        activePlugins.removeValue(forKey: feature)
        malloc_zone_pressure_relief(nil, 0)
    }

    private func instantiatePlugin(for feature: PliwFeatureID) -> PliwModulePlugin? {
        let bundle: Bundle
        if let cached = loadedBundles[feature] {
            bundle = cached
        } else {
            let url = downloader.bundleURL(for: feature)
            guard let opened = Bundle(url: url) else {
                lastLoadError = "Cannot open bundle for \(feature.rawValue)"
                return nil
            }
            do {
                try opened.loadAndReturnError()
            } catch {
                lastLoadError = error.localizedDescription
                return nil
            }
            loadedBundles[feature] = opened
            bundle = opened
        }

        guard let principalType = bundle.principalClass as? NSObject.Type else {
            lastLoadError = "Missing principal class in \(feature.rawValue)"
            return nil
        }
        let instance = principalType.init()
        guard let plugin = instance as? PliwModulePlugin else {
            lastLoadError = "Principal class does not conform to PliwModulePlugin"
            return nil
        }
        return plugin
    }

    static func currentMemoryFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard kerr == KERN_SUCCESS else { return 0 }
        return Double(info.phys_footprint) / (1024.0 * 1024.0)
    }
}
