// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "colormkdir",
    platforms: [.macOS(.v12)],
    targets: [
        .executableTarget(name: "colormkdir", path: "Sources/colormkdir")
    ]
)
