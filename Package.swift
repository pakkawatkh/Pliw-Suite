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
        )
    ],
    dependencies: [
        .package(path: "../Monkey-Tools"),
        .package(path: "../Pliw-Pad"),
        .package(path: "../Pliw-Face"),
        .package(path: "../Pliw-Mix"),
        .package(path: "../Pliw-Notch")
    ],
    targets: [
        .target(
            name: "PliwSuiteCore",
            path: "Sources/PliwSuiteCore"
        ),
        .executableTarget(
            name: "PliwSuite",
            dependencies: [
                "PliwSuiteCore",
                .product(name: "MonkeyTools", package: "Monkey-Tools"),
                .product(name: "PliwClick", package: "Pliw-Pad"),
                .product(name: "PliwFace", package: "Pliw-Face"),
                .product(name: "PliwMix", package: "Pliw-Mix"),
                .product(name: "PliwNotch", package: "Pliw-Notch")
            ],
            path: "Sources/PliwSuite",
            linkerSettings: [
                .linkedFramework("MultitouchSupport"),
                .unsafeFlags(["-F/System/Library/PrivateFrameworks"])
            ]
        ),
        .testTarget(
            name: "PliwSuiteTests",
            dependencies: ["PliwSuiteCore"],
            path: "Tests/PliwSuiteTests"
        )
    ]
)
