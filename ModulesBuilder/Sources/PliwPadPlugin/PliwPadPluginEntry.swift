import Foundation
import PliwClick
import PliwSuitePluginAPI

@objc(PliwPadPluginEntry)
@MainActor
public final class PliwPadPluginEntry: NSObject, PliwModulePlugin {
    private let runtime = PliwPadRuntime()

    public required override init() {
        super.init()
    }

    public var isRunning: Bool { runtime.isRunning }
    public func start() { runtime.start() }
    public func stop() { runtime.stop() }
    public func openSettings() { runtime.openSettings() }
    public func setLanguageCode(_ code: String) { runtime.setLanguageCode(code) }
}
