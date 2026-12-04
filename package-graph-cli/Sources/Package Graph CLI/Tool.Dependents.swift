internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph dependents-of`: the packages that depend on one package, one wave per distance.
    struct Dependents: Command.`Protocol`, Equatable {
        var package: Swift.String
        var root: Swift.String
        var depth: Swift.Int

        init(
            package: Swift.String = "",
            root: Swift.String = "",
            depth: Swift.Int = Swift.Int.max
        ) {
            self.package = package
            self.root = root
            self.depth = depth
        }
    }
}

extension Tool.Dependents {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "dependents-of",
            abstract: "List packages depending on <package>."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(
                \.package,
                name: "package",
                help: .init(abstract: "Upstream package name.")
            )
            Command.Option(
                \.root,
                name: Tool.Label.root,
                help: .init(abstract: "Workspace root (default: the current folder).")
            )
            Command.Option(
                \.depth,
                name: Tool.Label.depth,
                help: .init(abstract: "Wave depth (default .max).")
            )
        }
    }

    mutating func run() async throws(Command.Error) {
        let graph = try await Tool.graph(at: Tool.root(root))
        let waves = graph.dependents.waves(of: Package.Name(_unchecked: package), depth: Tool.count(depth))
        for wave in waves {
            for name in wave.packages.sorted() {
                print("[\(wave.depth)] \(name)")
            }
        }
    }
}
