// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Strata",
    platforms: [.macOS(.v14)],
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
