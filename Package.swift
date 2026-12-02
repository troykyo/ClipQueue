// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ClipQueue",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "ClipQueueCore"),
        .executableTarget(name: "ClipQueue", dependencies: ["ClipQueueCore"]),
        .testTarget(name: "ClipQueueCoreTests", dependencies: ["ClipQueueCore"]),
    ]
)
