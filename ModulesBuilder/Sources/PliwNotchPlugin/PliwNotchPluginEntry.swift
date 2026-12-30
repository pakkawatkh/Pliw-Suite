import Foundation
import PliwNotch
import PliwSuitePluginAPI

@objc(PliwNotchPluginEntry)
@MainActor
public final class PliwNotchPluginEntry: NSObject, PliwModulePlugin {
    private let runtime = PliwNotchRuntime()

    public required override init() {
        super.init()
    }

    public var isRunning: Bool { runtime.isRunning }
    public func start() { runtime.start() }
    public func stop() { runtime.stop() }
    public func openSettings() { runtime.openSettings() }
    public func setLanguageCode(_ code: String) { runtime.setLanguageCode(code) }
}
