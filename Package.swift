// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NeonDash",
    platforms: [.macOS(.v12)],
    targets: [
        .executableTarget(
            name: "NeonDash",
            path: "Sources/NeonDash"
        )
    ]
)
