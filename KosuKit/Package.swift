// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KosuKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "KosuCore", targets: ["KosuCore"]),
        .library(name: "KosuStore", targets: ["KosuStore"]),
        .library(name: "KosuMedia", targets: ["KosuMedia"]),
    ],
    targets: [
        .target(name: "KosuCore"),
        .target(name: "KosuStore", dependencies: ["KosuCore"]),
        .target(name: "KosuMedia"),
        .testTarget(name: "KosuCoreTests", dependencies: ["KosuCore"]),
        .testTarget(name: "KosuStoreTests", dependencies: ["KosuStore"]),
        .testTarget(name: "KosuMediaTests", dependencies: ["KosuMedia", "KosuCore"]),
    ]
)
