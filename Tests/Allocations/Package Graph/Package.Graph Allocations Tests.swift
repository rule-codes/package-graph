#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Package_Graph
    import Testing

    extension Allocations {

        private static func diamond() -> Package.Graph {
            func manifest(_ name: Swift.String, _ dependencies: [Swift.String]) -> Package.Manifest {
                Package.Manifest(
                    name: Package.Name(_unchecked: name),
                    toolsVersion: Version.Tools(major: 6, minor: 4),
                    dependencies: dependencies.map {
                        Package.Dependency(source: .path("../\($0)"), name: Package.Name(_unchecked: $0), products: ["L"])
                    }
                )
            }
            return Package.Graph(
                Package.Workspace(
                    root: "/w",
                    manifests: [manifest("a", ["b", "c"]), manifest("b", ["d"]), manifest("c", ["d"]), manifest("d", [])]
                )
            )
        }

        @Test
        func `Package.Graph.Edges.transitive(of:) grows the set it returns and the set it still visits`() {
            let edges = Self.diamond().dependencies
            Self.record("Package.Graph.Edges.transitive(of:)", expected: 3) {
                Benchmark.consume(edges.transitive(of: "a"))
            }
        }

        @Test
        func `Package.Graph.Edges.waves(of:depth:) makes a set per wave`() {
            let edges = Self.diamond().dependencies
            Self.record("Package.Graph.Edges.waves(of:depth:)", expected: 6) {
                Benchmark.consume(edges.waves(of: "a"))
            }
        }

        @Test
        func `Package.Graph.dot() sorts the packages and the targets of each`() {
            let graph = Self.diamond()
            Self.record("Package.Graph.dot()", expected: 11) {
                Benchmark.consume(graph.dot())
            }
        }

        @Test
        func `Package.Trait.Mismatch.all(in:) reads the targets and traits of each evaluation`() {
            let use = Package.Manifest.Target.Dependency.product(name: "Text", package: "text")
            let evaluations = [
                Package.Manifest.Evaluation(
                    name: "p",
                    toolsVersion: Version.Tools(major: 6, minor: 4),
                    dependencies: [
                        .init(
                            source: .fileSystem(identity: "text", path: "/w/text"),
                            traits: [.init(name: "Byte", condition: .init(traits: ["Other"]))]
                        )
                    ],
                    products: [.init(name: "P", kind: .library(.automatic), targets: ["P"])],
                    targets: [
                        .init(name: "P", kind: .regular, dependencies: [.target(name: "Q")]),
                        .init(name: "Q", kind: .regular, dependencies: [use], conditions: [use: .init(traits: ["Text"])]),
                    ],
                    traits: [.init(name: "Other"), .init(name: "Text")]
                )
            ]
            Self.record("Package.Trait.Mismatch.all(in:)", expected: 18) {
                Benchmark.consume(Package.Trait.Mismatch.all(in: evaluations))
            }
        }
    }
#endif
