// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KosuKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "KosuCore", targets: ["KosuCore"]),
        .library(name: "KosuStore", targets: ["KosuStore"]),
    ],
    targets: [
        .target(name: "KosuCore"),
        .target(name: "KosuStore", dependencies: ["KosuCore"]),
        .testTarget(name: "KosuCoreTests", dependencies: ["KosuCore"]),
        .testTarget(name: "KosuStoreTests", dependencies: ["KosuStore"]),
    ]
)
