// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "pliw-suite",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .executable(
            name: "pliw-suite",
            targets: ["PliwSuite"]
        ),
        .library(
            name: "PliwSuiteCore",
            targets: ["PliwSuiteCore"]
        ),
        .library(
            name: "PliwSuitePluginAPI",
            type: .dynamic,
            targets: ["PliwSuitePluginAPI"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "PliwSuitePluginAPI",
            path: "Sources/PliwSuitePluginAPI"
        ),
        .target(
            name: "PliwSuiteCore",
            path: "Sources/PliwSuiteCore"
        ),
        .executableTarget(
            name: "PliwSuite",
            dependencies: [
                "PliwSuiteCore",
                "PliwSuitePluginAPI"
            ],
            path: "Sources/PliwSuite"
        ),
        .testTarget(
            name: "PliwSuiteTests",
            dependencies: ["PliwSuiteCore"],
            path: "Tests/PliwSuiteTests"
        )
    ]
)
