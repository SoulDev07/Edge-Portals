// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "EdgePortals",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/Defaults", from: "8.0.0")
    ],
    targets: [
        .executableTarget(
            name: "EdgePortals",
            dependencies: [
                "Defaults"
            ],
            path: "Sources/EdgePortals"
        )
    ]
)
