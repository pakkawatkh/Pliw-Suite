import Foundation
import PliwFace
import PliwSuitePluginAPI

@objc(PliwFacePluginEntry)
@MainActor
public final class PliwFacePluginEntry: NSObject, PliwModulePlugin {
    private let runtime = PliwFaceRuntime()

    public required override init() {
        super.init()
    }

    public var isRunning: Bool { runtime.isRunning }
    public func start() { runtime.start() }
    public func stop() { runtime.stop() }
    public func openSettings() { runtime.openSettings() }
    public func setLanguageCode(_ code: String) { runtime.setLanguageCode(code) }
}
