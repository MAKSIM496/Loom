// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Check", platforms: [.macOS(.v10_13)], targets: [
    .target(name: "LoomUI"),
    .testTarget(name: "CheckTests", dependencies: ["LoomUI"])
], swiftLanguageModes: [.v5])
