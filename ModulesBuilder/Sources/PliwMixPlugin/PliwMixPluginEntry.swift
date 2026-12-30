import Foundation
import PliwMix
import PliwSuitePluginAPI

@objc(PliwMixPluginEntry)
@MainActor
public final class PliwMixPluginEntry: NSObject, PliwModulePlugin {
    private let runtime = PliwMixRuntime()

    public required override init() {
        super.init()
    }

    public var isRunning: Bool { runtime.isRunning }
    public func start() { runtime.start() }
    public func stop() { runtime.stop() }
    public func openSettings() { runtime.openMixerWindow() }
    public func setLanguageCode(_ code: String) { runtime.setLanguageCode(code) }
}
