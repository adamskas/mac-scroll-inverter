// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "MacScrollInverter",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(
            name: "MacScrollInverter",
            targets: ["MacScrollInverter"]
        ),
        .library(
            name: "MacScrollInverterCore",
            targets: ["MacScrollInverterCore"]
        )
    ],
    targets: [
        .target(
            name: "MacScrollInverterCore"
        ),
        .executableTarget(
            name: "MacScrollInverter",
            dependencies: ["MacScrollInverterCore"]
        ),
        .testTarget(
            name: "MacScrollInverterCoreTests",
            dependencies: ["MacScrollInverterCore"]
        )
    ]
)
