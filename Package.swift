// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "pointfreeco-swift-dependencies",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Dependencies", targets: ["Dependencies"]),
        .library(name: "DependenciesTestSupport", targets: ["DependenciesTestSupport"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/dependency", branch: "main")
    ],
    targets: [
        .target(
            name: "Dependencies",
            dependencies: [
                .product(name: "Dependency", package: "dependency")
            ]
        ),
        .target(
            name: "DependenciesTestSupport",
            dependencies: [
                .target(name: "Dependencies"),
                .product(name: "Dependency Test Support", package: "dependency"),
            ]
        ),
        .testTarget(
            name: "DependenciesTests",
            dependencies: [
                .target(name: "Dependencies"),
                .target(name: "DependenciesTestSupport"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .treatAllWarnings(as: .error),
        ]
}
