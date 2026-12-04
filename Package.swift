// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "colormkdir",
    platforms: [.macOS(.v12)],
    products: [
        .executable(name: "colormkdir", targets: ["colormkdir"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.0")
    ],
    targets: [
        .target(name: "ColorMkdirCore"),
        .executableTarget(
            name: "colormkdir",
            dependencies: [
                "ColorMkdirCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(name: "ColorMkdirCoreTests", dependencies: ["ColorMkdirCore"]),
    ]
)
