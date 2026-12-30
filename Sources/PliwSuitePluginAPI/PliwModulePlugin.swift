import Foundation

/// Objective-C/Swift dynamic plugin contract shared between Pliw Suite host
/// and each downloadable `.bundle` module pack.
@objc(PliwModulePlugin)
@MainActor
public protocol PliwModulePlugin: NSObjectProtocol {
    var isRunning: Bool { get }
    func start()
    func stop()
    func openSettings()
    func setLanguageCode(_ code: String)
}
