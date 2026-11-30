// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "anticlamshell",
    platforms: [.macOS(.v12)],
    targets: [
        .executableTarget(name: "anticlamshell")
    ]
)
