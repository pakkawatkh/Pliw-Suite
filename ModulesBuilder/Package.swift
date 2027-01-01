// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "pliw-suite-modules",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .library(name: "MonkeyToolsPlugin", type: .dynamic, targets: ["MonkeyToolsPlugin"]),
        .library(name: "PliwPadPlugin", type: .dynamic, targets: ["PliwPadPlugin"]),
        .library(name: "PliwFacePlugin", type: .dynamic, targets: ["PliwFacePlugin"]),
        .library(name: "PliwMixPlugin", type: .dynamic, targets: ["PliwMixPlugin"]),
        .library(name: "PliwNotchPlugin", type: .dynamic, targets: ["PliwNotchPlugin"])
    ],
    dependencies: [
        .package(path: ".."),
        .package(path: "../../Monkey-Tools"),
        .package(path: "../../Pliw-Pad"),
        .package(path: "../../Pliw-Face"),
        .package(path: "../../Pliw-Mix"),
        .package(path: "../../Pliw-Shelf")
    ],
    targets: [
        .target(
            name: "MonkeyToolsPlugin",
            dependencies: [
                .product(name: "PliwSuitePluginAPI", package: "Pliw-Suite"),
                .product(name: "MonkeyTools", package: "Monkey-Tools")
            ],
            path: "Sources/MonkeyToolsPlugin"
        ),
        .target(
            name: "PliwPadPlugin",
            dependencies: [
                .product(name: "PliwSuitePluginAPI", package: "Pliw-Suite"),
                .product(name: "PliwClick", package: "Pliw-Pad")
            ],
            path: "Sources/PliwPadPlugin",
            linkerSettings: [
                .linkedFramework("MultitouchSupport"),
                .unsafeFlags(["-F/System/Library/PrivateFrameworks"])
            ]
        ),
        .target(
            name: "PliwFacePlugin",
            dependencies: [
                .product(name: "PliwSuitePluginAPI", package: "Pliw-Suite"),
                .product(name: "PliwFace", package: "Pliw-Face")
            ],
            path: "Sources/PliwFacePlugin"
        ),
        .target(
            name: "PliwMixPlugin",
            dependencies: [
                .product(name: "PliwSuitePluginAPI", package: "Pliw-Suite"),
                .product(name: "PliwMix", package: "Pliw-Mix")
            ],
            path: "Sources/PliwMixPlugin"
        ),
        .target(
            name: "PliwNotchPlugin",
            dependencies: [
                .product(name: "PliwSuitePluginAPI", package: "Pliw-Suite"),
                .product(name: "PliwNotch", package: "Pliw-Shelf")
            ],
            path: "Sources/PliwNotchPlugin"
        )
    ]
)
