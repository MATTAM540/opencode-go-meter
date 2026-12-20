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
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .executableTarget(
            name: "OpenCodeGoMeter",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "Sources/OpenCodeGoMeter",
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        ),
        .testTarget(
            name: "OpenCodeGoMeterTests",
            dependencies: ["OpenCodeGoMeter"],
            path: "Tests/OpenCodeGoMeterTests"
        )
    ]
)
