// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "package-graph",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Package Graph", targets: ["Package Graph"]),
        .library(name: "Package Graph Rewrite", targets: ["Package Graph Rewrite"]),
        .executable(name: "package-graph", targets: ["Package Graph CLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/graph",
            branch: "main",
            traits: ["Algorithms"]
        ),
        .package(
            url: "https://github.com/rule-codes/package-manager",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/arguments", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/ascii", branch: "main", traits: ["Coder", "Parser", "Serializer"]),
        .package(url: "https://github.com/rule-codes/coder", branch: "main", traits: ["Carrier", "Map"]),
        .package(url: "https://github.com/rule-codes/ratio", branch: "main", traits: ["Bit", "Ordinal", "Difference"]),
        .package(url: "https://github.com/rule-codes/span", branch: "main", traits: ["Iterator"]),
        .package(url: "https://github.com/rule-codes/finite", branch: "main", traits: ["Tagged"]),
        .package(url: "https://github.com/rule-codes/memory", branch: "main", traits: ["Lock", "Map", "Shared", "Cursor"]),
    ],
    targets: [
        .target(
            name: "Package Graph",
            dependencies: [
                .product(name: "Graph", package: "graph"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "Package Manager", package: "package-manager"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Path", package: "path"),
            ],
            path: "Sources/Package Graph"
        ),
        .target(
            name: "Package Graph Rewrite",
            dependencies: [
                .target(name: "Package Graph"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
            ],
            path: "Sources/Package Graph Rewrite"
        ),
        .executableTarget(
            name: "Package Graph CLI",
            dependencies: [
                .target(name: "Package Graph"),
                .target(name: "Package Graph Rewrite"),
                .product(name: "Command", package: "arguments"),
                .product(name: "File System", package: "file-system"),
            ],
            path: "Sources/Package Graph CLI"
        ),
        .testTarget(
            name: "Package Graph Tests",
            dependencies: [
                .target(name: "Package Graph"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "RFC 3986 Standard Library Integration", package: "ietf-rfc-3986"),
            ]
        ),
        .testTarget(
            name: "Package Graph Rewrite Tests",
            dependencies: [
                .target(name: "Package Graph Rewrite"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    let ecosystem: [SwiftSetting] = [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("InferIsolatedConformances"),
    ]

    let package: [SwiftSetting] = []

    target.swiftSettings = (target.swiftSettings ?? []) + ecosystem + package
}
