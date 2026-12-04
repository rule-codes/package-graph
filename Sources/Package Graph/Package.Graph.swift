internal import Graph

extension Package {

    public struct Graph: ~Copyable, Swift.Sendable {
        @usableFromInline
        internal let manifestByName: [Package.Name: Package.Manifest]

        @usableFromInline
        internal let forward: [Package.Name: Swift.Set<Package.Name>]

        @usableFromInline
        internal let reverse: [Package.Name: Swift.Set<Package.Name>]

        internal let sequential: Graph::Graph.Sequential<Package.Manifest, Package.Manifest>

        internal let nodeByName: [Package.Name: Graph::Graph.Node<Package.Manifest>]

        internal let nameByNode: [Graph::Graph.Node<Package.Manifest>: Package.Name]

        public init(_ workspace: borrowing Workspace) {
            var manifestByName: [Package.Name: Package.Manifest] = [:]
            var forward: [Package.Name: Swift.Set<Package.Name>] = [:]
            var reverse: [Package.Name: Swift.Set<Package.Name>] = [:]
            var nodeByName: [Package.Name: Graph::Graph.Node<Package.Manifest>] = [:]
            var nameByNode: [Graph::Graph.Node<Package.Manifest>: Package.Name] = [:]
            var builder = Graph::Graph.Sequential<Package.Manifest, Package.Manifest>.Builder()

            for manifest in workspace.manifests {
                manifestByName[manifest.name] = manifest
                let node = builder.allocate(manifest)
                nodeByName[manifest.name] = node
                nameByNode[node] = manifest.name

                var dependencies = Swift.Set<Package.Name>()
                for dependency in manifest.dependencies {
                    dependencies.insert(dependency.name)
                    reverse[dependency.name, default: []].insert(manifest.name)
                }
                forward[manifest.name] = dependencies
            }

            self.manifestByName = manifestByName
            self.forward = forward
            self.reverse = reverse
            self.sequential = builder.build()
            self.nodeByName = nodeByName
            self.nameByNode = nameByNode
        }
    }
}

extension Package.Graph {

    /// The edges from each package to the packages it depends on.
    ///
    /// A dependency on a package outside the workspace counts here.
    public var dependencies: Edges {
        Edges(forward)
    }

    /// The edges from each package to the packages that depend on it.
    public var dependents: Edges {
        Edges(reverse)
    }

    public func manifest(for package: Package.Name) -> Package.Manifest? {
        manifestByName[package]
    }

    public var packages: Swift.Set<Package.Name> {
        Swift.Set(manifestByName.keys)
    }
}

extension Package.Graph {

    internal var extract: Graph::Graph.Adjacency.Extract<Package.Manifest, Package.Manifest, [Graph::Graph.Node<Package.Manifest>]> {
        let nodeByName = self.nodeByName
        return .init { manifest in
            manifest.dependencies.compactMap { nodeByName[$0.name] }
        }
    }

    /// Every strongly connected component of two or more packages, plus every package that depends on itself.
    public func cycles() -> [Cycle] {
        var result: [Cycle] = []
        for names in components() {
            if names.count >= 2 {
                result.append(Cycle(nodes: names))
            } else if let name = names.first, names.count == 1, forward[name]?.contains(name) == true {
                result.append(Cycle(nodes: names))
            }
        }
        return result.sorted { $0.nodes.lexicographicallyPrecedes($1.nodes) }
    }

    /// The packages of the workspace in topological order: dependencies before their dependents.
    public func order() throws(Self.Error) -> [Package.Name] {
        let traversal = sequential.traverse.topological(using: extract)
        guard !traversal.hasCycles else { throw .cycle }
        let names = traversal.compactMap { nameByNode[$0.node] }
        return Swift.Array(names.reversed())
    }

    /// The strongly connected components of the workspace, each sorted by name.
    public func components() -> [[Package.Name]] {
        let groups = sequential.analyze(using: extract).scc()
        return groups.map { group in
            group.compactMap { nameByNode[$0] }.sorted()
        }
    }

    /// The workspace as GraphViz DOT, with its nodes and edges sorted by name.
    public func dot() -> Swift.String {
        let sortedNames = manifestByName.keys.sorted()
        var output = "digraph PackageGraph {\n"
        for name in sortedNames {
            output += "  \"\(name.underlying)\";\n"
        }
        for source in sortedNames {
            guard let targets = forward[source] else { continue }
            for target in targets.sorted() where manifestByName[target] != nil {
                output += "  \"\(source.underlying)\" -> \"\(target.underlying)\";\n"
            }
        }
        output += "}\n"
        return output
    }
}
