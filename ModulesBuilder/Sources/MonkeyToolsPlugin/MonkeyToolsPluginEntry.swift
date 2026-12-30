import Foundation
import MonkeyTools
import PliwSuitePluginAPI

@objc(MonkeyToolsPluginEntry)
@MainActor
public final class MonkeyToolsPluginEntry: NSObject, PliwModulePlugin {
    private let runtime = MonkeyToolsRuntime()

    public required override init() {
        super.init()
    }

    public var isRunning: Bool { runtime.isRunning }
    public func start() { runtime.start(showStatusItem: false) }
    public func stop() { runtime.stop() }
    public func openSettings() { runtime.openSettings() }
    public func setLanguageCode(_ code: String) { runtime.setLanguageCode(code) }
}
