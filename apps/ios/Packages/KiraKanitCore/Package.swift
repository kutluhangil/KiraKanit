// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KiraKanitCore",
    platforms: [
        .iOS("26.0"),
        .macOS(.v15)
    ],
    products: [
        .library(name: "KiraKanitCore", targets: ["KiraKanitCore"])
    ],
    targets: [
        .target(
            name: "KiraKanitCore",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "KiraKanitCoreTests",
            dependencies: ["KiraKanitCore"]
        )
    ]
)
