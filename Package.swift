// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OpenCodeGoMeter",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "OpenCodeGoMeter", targets: ["OpenCodeGoMeter"])
    ],
    targets: [
        .executableTarget(
            name: "OpenCodeGoMeter",
            path: "Sources/OpenCodeGoMeter"
        ),
        .testTarget(
            name: "OpenCodeGoMeterTests",
            dependencies: ["OpenCodeGoMeter"],
            path: "Tests/OpenCodeGoMeterTests"
        )
    ]
)
