// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Strata",
    platforms: [
        .macOS(.v10_13),
        .iOS(.v12),
        .tvOS(.v12),
        .watchOS(.v4),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "Strata",
            targets: ["Strata"]),
    ],
    targets: [
        .target(
            name: "Strata"),
        .testTarget(
            name: "StrataTests",
            dependencies: ["Strata"]
        ),
        .executableTarget(
            name: "Benchmarks",
            dependencies: ["Strata"]
        ),
    ]
)
