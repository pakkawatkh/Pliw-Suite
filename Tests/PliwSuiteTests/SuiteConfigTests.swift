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

    func testManifestDecodingAndChecksum() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("pliw-test-\(UUID().uuidString).bin")
        try Data("pliw-suite-pack".utf8).write(to: tmp)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let hash = try ModuleIntegrity.sha256Hex(of: tmp)
        XCTAssertEqual(hash.count, 64)

        let info = ModulePackInfo(id: "pliw-mix", version: "0.1.0", sizeBytes: 1_572_864, sha256: hash, filename: "pliw-mix.zip")
        XCTAssertEqual(info.formattedSize, "1.5 MB")

        let manifest = ModulePackManifest(modules: [info])
        let encoded = try JSONEncoder().encode(manifest)
        let decoded = try JSONDecoder().decode(ModulePackManifest.self, from: encoded)
        XCTAssertEqual(decoded.modules.count, 1)
        XCTAssertEqual(decoded.modules[0].sha256, hash)
    }

    func testSemanticVersionComparison() {
        XCTAssertTrue(ModuleVersionComparator.isNewer("0.2.0", than: "0.1.0"))
        XCTAssertTrue(ModuleVersionComparator.isNewer("1.0.0", than: "0.9.9"))
        XCTAssertTrue(ModuleVersionComparator.isNewer("0.1.10", than: "0.1.2"))
        XCTAssertFalse(ModuleVersionComparator.isNewer("0.1.0", than: "0.1.0"))
        XCTAssertFalse(ModuleVersionComparator.isNewer("0.1.0", than: "0.2.0"))
    }
}
