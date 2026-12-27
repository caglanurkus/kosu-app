// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KosuCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "KosuCore", targets: ["KosuCore"]),
    ],
    targets: [
        .target(name: "KosuCore"),
        .testTarget(name: "KosuCoreTests", dependencies: ["KosuCore"]),
    ]
)
