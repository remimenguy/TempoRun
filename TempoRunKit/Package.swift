// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "TempoRunKit",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "TempoRunKit", targets: ["TempoRunKit"])
    ],
    targets: [
        .target(name: "TempoRunKit"),
        .testTarget(name: "TempoRunKitTests", dependencies: ["TempoRunKit"])
    ],
    swiftLanguageModes: [.v6]
)
