extension Package.Graph {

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

    public func direct(of package: Package.Name) -> Swift.Set<Package.Name> {
        adjacency[package] ?? []
    }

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
            distance = distance.add.saturating(.one)
        }
        return waves
    }
}

extension Package.Graph.Edges: Swift.Equatable {}
extension Package.Graph.Edges: Swift.Hashable {}
