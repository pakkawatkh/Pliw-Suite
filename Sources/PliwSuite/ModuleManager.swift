import AppKit
import Combine
import Darwin
import Foundation
import MonkeyTools
import PliwClick
import PliwFace
import PliwMix
import PliwNotch
import PliwSuiteCore

@MainActor
final class ModuleManager: ObservableObject {
    let config: SuiteConfig

    // Lazy instances: stay nil when toggled OFF so zero memory/timers/taps are held.
    private var monkeyTools: MonkeyToolsRuntime?
    private var pliwPad: PliwPadRuntime?
    private var pliwFace: PliwFaceRuntime?
    private var pliwMix: PliwMixRuntime?
    private var pliwNotch: PliwNotchRuntime?

    @Published private(set) var activeCount: Int = 0
    @Published private(set) var memoryMB: Double = 0
    private var cancellables = Set<AnyCancellable>()

    init(config: SuiteConfig) {
        self.config = config
        config.$language
            .dropFirst()
            .sink { [weak self] lang in
                self?.syncLanguageToActiveModules(lang)
            }
            .store(in: &cancellables)
    }

    func startEnabledModules() {
        for feature in PliwFeatureID.allCases where config.isEnabled(feature) {
            startModule(feature)
        }
        refreshStats()
    }

    func setFeature(_ feature: PliwFeatureID, enabled: Bool) {
        config.setEnabled(feature, enabled)
        if enabled {
            startModule(feature)
        } else {
            stopModule(feature)
        }
        refreshStats()
    }

    func stopAllModules() {
        for feature in PliwFeatureID.allCases {
            stopModule(feature)
        }
        refreshStats()
    }

    func openSettings(for feature: PliwFeatureID) {
        if !config.isEnabled(feature) {
            setFeature(feature, enabled: true)
        }
        switch feature {
        case .monkeyTools:
            monkeyTools?.openSettings()
        case .pliwPad:
            pliwPad?.openSettings()
        case .pliwFace:
            pliwFace?.openSettings()
        case .pliwMix:
            pliwMix?.openMixerWindow()
        case .pliwNotch:
            pliwNotch?.openSettings()
        }
    }

    func primaryAction(for feature: PliwFeatureID) {
        if !config.isEnabled(feature) {
            setFeature(feature, enabled: true)
        }
        switch feature {
        case .monkeyTools:
            monkeyTools?.toggleClipboardPanel()
        case .pliwPad:
            pliwPad?.openSettings()
        case .pliwFace:
            pliwFace?.openSettings()
        case .pliwMix:
            pliwMix?.openMixerWindow()
        case .pliwNotch:
            pliwNotch?.togglePanel()
        }
    }

    func refreshStats() {
        activeCount = config.enabledFeatures.count
        memoryMB = Self.currentMemoryFootprintMB()
    }

    private func syncLanguageToActiveModules(_ lang: SuiteLanguage) {
        let code = lang.rawValue
        monkeyTools?.setLanguageCode(code)
        pliwPad?.setLanguageCode(code)
        pliwFace?.setLanguageCode(code)
        pliwMix?.setLanguageCode(code)
        pliwNotch?.setLanguageCode(code)
    }

    private func startModule(_ feature: PliwFeatureID) {
        let langCode = config.language.rawValue
        switch feature {
        case .monkeyTools:
            let runtime = monkeyTools ?? MonkeyToolsRuntime()
            monkeyTools = runtime
            runtime.setLanguageCode(langCode)
            runtime.start(showStatusItem: false)
        case .pliwPad:
            let runtime = pliwPad ?? PliwPadRuntime()
            pliwPad = runtime
            runtime.setLanguageCode(langCode)
            runtime.start()
        case .pliwFace:
            let runtime = pliwFace ?? PliwFaceRuntime()
            pliwFace = runtime
            runtime.setLanguageCode(langCode)
            runtime.start()
        case .pliwMix:
            let runtime = pliwMix ?? PliwMixRuntime()
            pliwMix = runtime
            runtime.setLanguageCode(langCode)
            runtime.start()
        case .pliwNotch:
            let runtime = pliwNotch ?? PliwNotchRuntime()
            pliwNotch = runtime
            runtime.setLanguageCode(langCode)
            runtime.start()
        }
    }

    private func stopModule(_ feature: PliwFeatureID) {
        switch feature {
        case .monkeyTools:
            monkeyTools?.stop()
            monkeyTools = nil
        case .pliwPad:
            pliwPad?.stop()
            pliwPad = nil
        case .pliwFace:
            pliwFace?.stop()
            pliwFace = nil
        case .pliwMix:
            pliwMix?.stop()
            pliwMix = nil
        case .pliwNotch:
            pliwNotch?.stop()
            pliwNotch = nil
        }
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
