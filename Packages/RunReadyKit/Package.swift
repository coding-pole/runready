// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RunReadyKit",
    platforms: [.iOS("27.0"), .watchOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "Data", targets: ["Data"]),
        .library(name: "DemoData", targets: ["DemoData"]),
    ],
    targets: [
        // Domain imports Foundation only (architecture D-2).
        .target(name: "Domain"),
        .target(name: "Data", dependencies: ["Domain"]),
        .target(name: "DemoData", dependencies: ["Domain"]),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(name: "DataTests", dependencies: ["Data", "Domain"]),
        .testTarget(name: "DemoDataTests", dependencies: ["DemoData", "Domain"]),
    ],
    swiftLanguageModes: [.v6]
)
