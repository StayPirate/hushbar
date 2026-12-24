// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Hushbar",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure logic: no Core Audio, no Carbon, no UI.
        .target(name: "HushbarCore"),
        .executableTarget(name: "Hushbar", dependencies: ["HushbarCore"]),
        .testTarget(name: "HushbarCoreTests", dependencies: ["HushbarCore"]),
    ]
)
