import File_System
import IETF_RFC_3986
import Path
import Testing

@testable import Package_Graph

private func temporary() throws(Path::Path.Error) -> Path::Path {
    try Path::Path("/tmp" as Swift.String)
}

enum `Package.Graph Tests` {}

extension `Package.Graph Tests` {
    @Suite
    struct `Package.Graph` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Package.Graph Tests`.`Package.Graph`.Unit {
    @Test
    func `Empty workspace produces empty graph`() throws {
        let workspace = try Package.Workspace(root: temporary(), manifests: [])
        let graph = Package.Graph(workspace)
        #expect(graph.packages.isEmpty)
        #expect(graph.dependents.direct(of: "anything").isEmpty)
        #expect(graph.dependencies.direct(of: "anything").isEmpty)
    }

    @Test
    func `Single package, no deps`() throws {
        let manifest = Package.Manifest(
            name: "swift-leaf",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: []
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [manifest])
        let graph = Package.Graph(workspace)

        #expect(graph.packages == ["swift-leaf"])
        #expect(graph.dependents.direct(of: "swift-leaf").isEmpty)
        #expect(graph.dependencies.direct(of: "swift-leaf").isEmpty)
        #expect(graph.manifest(for: "swift-leaf") != nil)
    }

    @Test
    func `Linear chain A→B→C: reverse-dep queries`() throws {
        let a = Package.Manifest(
            name: "swift-a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                Package.Dependency(
                    source: .path("../swift-b"),
                    name: "swift-b",
                    products: ["B"]
                )
            ]
        )
        let b = Package.Manifest(
            name: "swift-b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                Package.Dependency(
                    source: .path("../swift-c"),
                    name: "swift-c",
                    products: ["C"]
                )
            ]
        )
        let c = Package.Manifest(name: "swift-c", toolsVersion: Version.Tools(major: 6, minor: 3))

        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b, c])
        let graph = Package.Graph(workspace)

        #expect(graph.dependents.direct(of: "swift-c") == ["swift-b"])
        #expect(graph.dependents.direct(of: "swift-b") == ["swift-a"])
        #expect(graph.dependents.direct(of: "swift-a").isEmpty)

        let waves = graph.dependents.waves(of: "swift-c", depth: .max)
        #expect(waves.count == 2)
        #expect(waves[0].depth == 1)
        #expect(waves[0].packages == ["swift-b"])
        #expect(waves[1].depth == 2)
        #expect(waves[1].packages == ["swift-a"])
    }

    @Test
    func `Diamond A→B, A→C, B→D, C→D: D's dependents collapse to wave 2`() throws {
        let a = Package.Manifest(
            name: "swift-a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-b"), name: "swift-b", products: ["B"]),
                .init(source: .path("../swift-c"), name: "swift-c", products: ["C"]),
            ]
        )
        let b = Package.Manifest(
            name: "swift-b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-d"), name: "swift-d", products: ["D"])
            ]
        )
        let c = Package.Manifest(
            name: "swift-c",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-d"), name: "swift-d", products: ["D"])
            ]
        )
        let d = Package.Manifest(name: "swift-d", toolsVersion: Version.Tools(major: 6, minor: 3))

        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b, c, d])
        let graph = Package.Graph(workspace)

        #expect(graph.dependents.direct(of: "swift-d") == ["swift-b", "swift-c"])

        let waves = graph.dependents.waves(of: "swift-d", depth: .max)
        #expect(waves.count == 2)
        #expect(waves[0].packages == ["swift-b", "swift-c"])
        #expect(waves[1].packages == ["swift-a"])
    }

    @Test
    func `Depth limit truncates wave list`() throws {

        let manifests: [Package.Manifest] = [
            .init(
                name: "a",
                toolsVersion: Version.Tools(major: 6, minor: 3),
                dependencies: [.init(source: .path("../b"), name: "b", products: ["B"])]
            ),
            .init(
                name: "b",
                toolsVersion: Version.Tools(major: 6, minor: 3),
                dependencies: [.init(source: .path("../c"), name: "c", products: ["C"])]
            ),
            .init(
                name: "c",
                toolsVersion: Version.Tools(major: 6, minor: 3),
                dependencies: [.init(source: .path("../d"), name: "d", products: ["D"])]
            ),
            .init(name: "d", toolsVersion: Version.Tools(major: 6, minor: 3)),
        ]
        let workspace = try Package.Workspace(root: temporary(), manifests: manifests)
        let graph = Package.Graph(workspace)

        let waves1 = graph.dependents.waves(of: "d", depth: 1)
        #expect(waves1.count == 1)
        #expect(waves1[0].packages == ["c"])

        let waves2 = graph.dependents.waves(of: "d", depth: 2)
        #expect(waves2.count == 2)

        let wavesAll = graph.dependents.waves(of: "d", depth: .max)
        #expect(wavesAll.count == 3)
    }

    @Test
    func `Graphs of the same manifests in another order are equal`() throws {
        let leaf = Package.Manifest(name: "swift-leaf", toolsVersion: Version.Tools(major: 6, minor: 3))
        let other = Package.Manifest(name: "swift-other", toolsVersion: Version.Tools(major: 6, minor: 3))
        let first = Package.Graph(try Package.Workspace(root: temporary(), manifests: [leaf, other]))
        let second = Package.Graph(try Package.Workspace(root: temporary(), manifests: [other, leaf]))
        let equal = first == second

        #expect(equal)
    }

    @Test
    func `Empty graph: structural queries return empty results`() throws {
        let workspace = try Package.Workspace(root: temporary(), manifests: [])
        let graph = Package.Graph(workspace)

        #expect(graph.cycles().isEmpty)
        let topo = try graph.order()
        #expect(topo.isEmpty)
        #expect(graph.components().isEmpty)
        #expect(graph.dot() == "digraph PackageGraph {\n}\n")
    }

    @Test
    func `Topological order: linear chain returns dependencies first`() throws {

        let root = Package.Manifest(
            name: "swift-root",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-middle"), name: "swift-middle", products: ["Middle"])
            ]
        )
        let middle = Package.Manifest(
            name: "swift-middle",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-leaf"), name: "swift-leaf", products: ["Leaf"])
            ]
        )
        let leaf = Package.Manifest(name: "swift-leaf", toolsVersion: Version.Tools(major: 6, minor: 3))

        let workspace = try Package.Workspace(root: temporary(), manifests: [root, middle, leaf])
        let graph = Package.Graph(workspace)

        let order = try graph.order()
        #expect(order == ["swift-leaf", "swift-middle", "swift-root"])
    }

    @Test
    func `Topological order: diamond honors dependency precedence`() throws {

        let a = Package.Manifest(
            name: "a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../b"), name: "b", products: ["B"]),
                .init(source: .path("../c"), name: "c", products: ["C"]),
            ]
        )
        let b = Package.Manifest(
            name: "b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../d"), name: "d", products: ["D"])]
        )
        let c = Package.Manifest(
            name: "c",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../d"), name: "d", products: ["D"])]
        )
        let d = Package.Manifest(name: "d", toolsVersion: Version.Tools(major: 6, minor: 3))

        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b, c, d])
        let graph = Package.Graph(workspace)

        let order = try graph.order()
        let aIdx = order.firstIndex(of: "a")!
        let bIdx = order.firstIndex(of: "b")!
        let cIdx = order.firstIndex(of: "c")!
        let dIdx = order.firstIndex(of: "d")!

        #expect(dIdx < bIdx)
        #expect(dIdx < cIdx)
        #expect(bIdx < aIdx)
        #expect(cIdx < aIdx)
    }

    @Test
    func `Topological order: a cycle throws`() throws {

        let a = Package.Manifest(
            name: "a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../b"), name: "b", products: ["B"])]
        )
        let b = Package.Manifest(
            name: "b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../a"), name: "a", products: ["A"])]
        )

        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b])
        let graph = Package.Graph(workspace)

        #expect(throws: Package.Graph.Error.self) {
            _ = try graph.order()
        }

        do throws(Package.Graph.Error) {
            _ = try graph.order()
            Issue.record("expected the cycle error")
        } catch {
            #expect(error == .cycle)
        }
    }

    @Test
    func `Cycles: acyclic graph returns empty`() throws {
        let leaf = Package.Manifest(name: "leaf", toolsVersion: Version.Tools(major: 6, minor: 3))
        let root = Package.Manifest(
            name: "root",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../leaf"), name: "leaf", products: ["Leaf"])]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [root, leaf])
        let graph = Package.Graph(workspace)

        #expect(graph.cycles().isEmpty)
    }

    @Test
    func `Cycles: two-node cycle is reported`() throws {

        let a = Package.Manifest(
            name: "a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../b"), name: "b", products: ["B"])]
        )
        let b = Package.Manifest(
            name: "b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../a"), name: "a", products: ["A"])]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b])
        let graph = Package.Graph(workspace)

        let cycles = graph.cycles()
        #expect(cycles.count == 1)
        #expect(cycles[0].nodes == ["a", "b"])
    }

    @Test
    func `Cycles: self-loop is reported`() throws {

        let a = Package.Manifest(
            name: "a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("./a"), name: "a", products: ["A"])]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [a])
        let graph = Package.Graph(workspace)

        let cycles = graph.cycles()
        #expect(cycles.count == 1)
        #expect(cycles[0].nodes == ["a"])
    }

    @Test
    func `SCC: linear chain yields singleton components`() throws {
        let leaf = Package.Manifest(name: "leaf", toolsVersion: Version.Tools(major: 6, minor: 3))
        let middle = Package.Manifest(
            name: "middle",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../leaf"), name: "leaf", products: ["Leaf"])]
        )
        let root = Package.Manifest(
            name: "root",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../middle"), name: "middle", products: ["Middle"])]
        )

        let workspace = try Package.Workspace(root: temporary(), manifests: [root, middle, leaf])
        let graph = Package.Graph(workspace)

        let sccs = graph.components()
        #expect(sccs.count == 3)
        #expect(sccs.allSatisfy { $0.count == 1 })

        let flat = Swift.Set(sccs.flatMap { $0 })
        #expect(flat == ["leaf", "middle", "root"])
    }

    @Test
    func `SCC: two-cycle yields one component`() throws {
        let a = Package.Manifest(
            name: "a",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../b"), name: "b", products: ["B"])]
        )
        let b = Package.Manifest(
            name: "b",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [.init(source: .path("../a"), name: "a", products: ["A"])]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [a, b])
        let graph = Package.Graph(workspace)

        let sccs = graph.components()
        #expect(sccs.count == 1)
        #expect(sccs[0] == ["a", "b"])
    }

    @Test
    func `DOT: linear chain emits sorted nodes and edges`() throws {
        let leaf = Package.Manifest(name: "swift-leaf", toolsVersion: Version.Tools(major: 6, minor: 3))
        let root = Package.Manifest(
            name: "swift-root",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(source: .path("../swift-leaf"), name: "swift-leaf", products: ["Leaf"])
            ]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [root, leaf])
        let graph = Package.Graph(workspace)

        let expected = """
            digraph PackageGraph {
              "swift-leaf";
              "swift-root";
              "swift-root" -> "swift-leaf";
            }

            """
        #expect(graph.dot() == expected)
    }

    @Test
    func `DOT: external dependencies are omitted`() throws {

        let local = Package.Manifest(
            name: "local",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                .init(
                    source: .url(try IETF.RFC.`3986`.URI("https://example.invalid/external"), from: Version.Semantic(major: 1, minor: 0, patch: 0)),
                    name: "external",
                    products: ["External"]
                )
            ]
        )
        let workspace = try Package.Workspace(root: temporary(), manifests: [local])
        let graph = Package.Graph(workspace)

        let expected = """
            digraph PackageGraph {
              "local";
            }

            """
        #expect(graph.dot() == expected)
    }
}

extension `Package.Graph Tests`.`Package.Graph`.Unit {
    private func manifest(_ name: Swift.String, _ dependencies: [Swift.String]) -> Package.Manifest {
        Package.Manifest(
            name: Package.Name(_unchecked: name),
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: dependencies.map {
                Package.Dependency(source: .path("../\($0)"), name: Package.Name(_unchecked: $0), products: ["Library"])
            }
        )
    }

    @Test
    func `the transitive dependencies of a package are all it reaches, itself only through a cycle`() throws {
        let graph = Package.Graph(
            try Package.Workspace(root: temporary(), manifests: [manifest("a", ["b", "c"]), manifest("b", ["c"]), manifest("c", [])])
        )

        #expect(graph.dependencies.transitive(of: "a") == ["b", "c"])
        #expect(graph.dependents.transitive(of: "c") == ["a", "b"])
        #expect(graph.dependencies.transitive(of: "c").isEmpty)
    }

    @Test
    func `two cycles come in the order of their members`() throws {
        let graph = Package.Graph(
            try Package.Workspace(
                root: temporary(),
                manifests: [manifest("c", ["d"]), manifest("d", ["c"]), manifest("a", ["b"]), manifest("b", ["a"])]
            )
        )

        #expect(graph.cycles().map(\.nodes) == [["a", "b"], ["c", "d"]])
    }

    @Test
    func `a package that depends on itself is in no wave of its own`() throws {
        let graph = Package.Graph(
            try Package.Workspace(root: temporary(), manifests: [manifest("a", ["a", "b"]), manifest("b", ["a"]), manifest("c", ["c"])])
        )

        #expect(graph.dependencies.waves(of: "a").map(\.packages) == [["b"]])
        #expect(graph.dependencies.waves(of: "c").isEmpty)
        #expect(graph.dependencies.transitive(of: "a") == ["a", "b"])
    }

    @Test
    func `a wave holds only the packages no earlier wave holds, and depth zero holds none`() throws {
        let graph = Package.Graph(
            try Package.Workspace(
                root: temporary(),
                manifests: [manifest("a", ["b", "c"]), manifest("b", ["c", "d"]), manifest("c", []), manifest("d", ["b"])]
            )
        )

        #expect(graph.dependencies.waves(of: "a").map(\.packages) == [["b", "c"], ["d"]])
        #expect(graph.dependencies.waves(of: "a").map(\.depth) == [1, 2])
        #expect(graph.dependencies.waves(of: "a", depth: 0).isEmpty)
        #expect(graph.dependencies.transitive(of: "a") == ["b", "c", "d"])
    }
}
