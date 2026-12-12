// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Joutube",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "JoutubeCore", path: "src/Core"),
        .executableTarget(name: "Joutube", dependencies: ["JoutubeCore"], path: "src/App"),
        // Plain check runner: Swift Testing / XCTest need full Xcode, not just the Command Line Tools.
        .executableTarget(name: "JoutubeChecks", dependencies: ["JoutubeCore"], path: "src/Checks"),
    ],
    swiftLanguageModes: [.v5]
)
