// swift-tools-version: 6.2

import PackageDescription

let package: Package = .init(
    name: "SaveHistory",
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", branch: "main"),
        .package(url: "https://github.com/mbernson/SwiftGit2", branch: "swift-package-manager"),
    ],
    targets: [
        .executableTarget(
            name: "SaveHistory",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftGit2", package: "SwiftGit2"),
            ],
        ),
    ],
)
