// swift-tools-version:5.9
// The customs list logic, shared with the app (the app compiles these same files).
// Run `swift test` in this folder to check it.
import PackageDescription

let package = Package(
    name: "GearCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "GearCore", targets: ["GearCore"])],
    targets: [
        .target(name: "GearCore"),
        .testTarget(name: "GearCoreTests", dependencies: ["GearCore"]),
    ]
)
