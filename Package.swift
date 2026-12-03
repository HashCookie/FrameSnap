// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FrameSnap",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "FrameSnap", targets: ["FrameSnap"])
    ],
    targets: [
        .target(
            name: "FrameSnapCore",
            path: "Sources/FrameSnapCore"
        ),
        .executableTarget(
            name: "FrameSnap",
            dependencies: ["FrameSnapCore"],
            path: "Sources/FrameSnap"
        ),
        .testTarget(
            name: "FrameSnapTests",
            dependencies: ["FrameSnapCore"],
            path: "Tests/FrameSnapTests"
        )
    ]
)
