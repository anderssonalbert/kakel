// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Kakel",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "KakelApp", targets: ["KakelApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "3.1.0"),
    ],
    targets: [
        .target(name: "KakelCore"),
        .executableTarget(
            name: "KakelApp",
            dependencies: [
                "KakelCore",
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "KakelCoreTests",
            dependencies: ["KakelCore"]
        ),
    ]
)
