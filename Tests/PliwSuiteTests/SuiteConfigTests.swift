import XCTest
@testable import PliwSuiteCore

final class SuiteConfigTests: XCTestCase {
    func testDefaultEnabledFeaturesIsEmpty() {
        let suiteName = "com.local.pliw-suite.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let config = SuiteConfig(defaults: defaults)
        XCTAssertTrue(config.enabledFeatures.isEmpty)
    }

    func testTogglePersistsAcrossInstances() {
        let suiteName = "com.local.pliw-suite.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let config1 = SuiteConfig(defaults: defaults)
        config1.setEnabled(.monkeyTools, true)
        config1.setEnabled(.pliwPad, true)
        config1.language = .en

        let config2 = SuiteConfig(defaults: defaults)
        XCTAssertTrue(config2.isEnabled(.monkeyTools))
        XCTAssertTrue(config2.isEnabled(.pliwPad))
        XCTAssertFalse(config2.isEnabled(.pliwFace))
        XCTAssertEqual(config2.language, .en)

        config2.setEnabled(.pliwPad, false)
        let config3 = SuiteConfig(defaults: defaults)
        XCTAssertFalse(config3.isEnabled(.pliwPad))
    }
}
