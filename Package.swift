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
        .library(name: "Package Graph Syntax", targets: ["Package Graph Syntax"]),
    ],
    traits: [
        .trait(
            name: "SwiftSyntax",
            description: "Builds Package Graph Syntax, which reads sources and rewrites manifests with swift-syntax."
        )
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
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Package Graph",
            dependencies: [
                .product(name: "Graph", package: "graph"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "Package Manager", package: "package-manager"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Path", package: "path"),
                .product(name: "Product Macro", package: "product"),
            ],
            path: "Sources/Package Graph"
        ),
        .target(
            name: "Package Graph Syntax",
            dependencies: [
                .target(name: "Package Graph"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["SwiftSyntax"])),
            ],
            path: "Sources/Package Graph Syntax"
        ),
        .testTarget(
            name: "Package Graph Tests",
            dependencies: [
                .target(name: "Package Graph"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "Package Manager", package: "package-manager"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Package Graph Syntax Tests",
            dependencies: [
                .target(name: "Package Graph Syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
            ]
        ),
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
