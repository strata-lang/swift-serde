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

// swift-docc-plugin provides the `generate-documentation` command used to build
// the DocC site. It is only needed by maintainers and CI, so it is gated behind
// an environment variable to keep Strata dependency-free for consumers.
//
// To build documentation locally:
//     STRATA_BUILD_DOCS=1 swift package generate-documentation --target Strata
if Context.environment["STRATA_BUILD_DOCS"] != nil {
    package.dependencies.append(
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.0.0")
    )
}
