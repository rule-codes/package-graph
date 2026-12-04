extension Package.Graph {

    /// The edges of the graph in one direction: from each package to its dependencies, or to its dependents.
    ///
    /// `Package.Graph.dependencies` and `Package.Graph.dependents` return one. The edges are copied out of the graph,
    /// so a value outlives the graph it came from.
    public struct Edges: Swift.Sendable {

        @usableFromInline
        internal let adjacency: [Package.Name: Swift.Set<Package.Name>]

        @usableFromInline
        internal init(_ adjacency: [Package.Name: Swift.Set<Package.Name>]) {
            self.adjacency = adjacency
        }
    }
}

extension Package.Graph.Edges {

    /// The packages one edge away from `package`.
    public func direct(of package: Package.Name) -> Swift.Set<Package.Name> {
        adjacency[package] ?? []
    }

    /// The packages any number of edges away from `package`.
    public func transitive(of package: Package.Name) -> Swift.Set<Package.Name> {
        var visited: Swift.Set<Package.Name> = []
        var frontier: Swift.Set<Package.Name> = direct(of: package)
        while let next = frontier.first {
            frontier.remove(next)
            guard !visited.contains(next) else { continue }
            visited.insert(next)
            for neighbor in direct(of: next) where !visited.contains(neighbor) {
                frontier.insert(neighbor)
            }
        }
        return visited
    }

    /// The packages up to `depth` edges away from `package`, one wave per distance.
    ///
    /// A package appears once, in the wave of its shortest path. A depth of zero returns no waves.
    public func waves(of package: Package.Name, depth: Cardinal = .max) -> [Package.Graph.Wave] {
        var waves: [Package.Graph.Wave] = []
        var visited: Swift.Set<Package.Name> = [package]
        var current: Swift.Set<Package.Name> = direct(of: package)
        var distance: Cardinal = .one
        while !current.isEmpty, distance <= depth {
            let wave = current.subtracting(visited)
            guard !wave.isEmpty else { break }
            waves.append(Package.Graph.Wave(depth: distance, packages: wave))
            visited.formUnion(wave)
            var next: Swift.Set<Package.Name> = []
            for node in wave {
                for neighbor in direct(of: node) where !visited.contains(neighbor) {
                    next.insert(neighbor)
                }
            }
            current = next
            distance += .one
        }
        return waves
    }
}
