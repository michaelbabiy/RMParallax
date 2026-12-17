// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "RMParallax",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(name: "RMParallax", targets: ["RMParallax"]),
    ],
    targets: [
        .target(
            name: "RMParallax",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "RMParallaxTests",
            dependencies: ["RMParallax"]
        ),
    ]
)
