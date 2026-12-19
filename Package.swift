// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "EdgePortals",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/Defaults", from: "9.0.9")
    ],
    targets: [
        .executableTarget(
            name: "EdgePortals",
            dependencies: [
                "Defaults"
            ],
            path: "Sources/EdgePortals"
        ),
        .testTarget(
            name: "EdgePortalsTests",
            dependencies: ["EdgePortals", "Defaults"]
        )
    ]
)
