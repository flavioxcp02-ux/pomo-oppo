// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PomoOppo",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "PomoOppo", path: "Sources/PomoOppo")
    ]
)
