// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "package-graph-cli",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .executable(name: "package-graph", targets: ["Package Graph CLI"])
    ],
    dependencies: [
        .package(name: "package-graph", path: "..", traits: ["SwiftSyntax"]),
        .package(url: "https://github.com/rule-codes/command", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
    ],
    targets: [
        .executableTarget(
            name: "Package Graph CLI",
            dependencies: [
                .product(name: "Package Graph", package: "package-graph"),
                .product(name: "Package Graph Rewrite", package: "package-graph"),
                .product(name: "Command", package: "command"),
                .product(name: "File System", package: "file-system"),
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
