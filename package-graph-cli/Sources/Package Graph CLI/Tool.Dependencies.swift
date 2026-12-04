internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph dependencies-of`: every package that one package depends on, directly or not.
    struct Dependencies: Command.`Protocol`, Equatable {
        var package: Swift.String
        var root: Swift.String

        init(
            package: Swift.String = "",
            root: Swift.String = ""
        ) {
            self.package = package
            self.root = root
        }
    }
}

extension Tool.Dependencies {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "dependencies-of",
            abstract: "List packages <package> depends on."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(
                \.package,
                name: "package",
                help: .init(abstract: "Downstream package name.")
            )
            Command.Option(
                \.root,
                name: Tool.Label.root,
                help: .init(abstract: "Workspace root (default: the current folder).")
            )
        }
    }

    mutating func run() async throws(Command.Error) {
        let graph = try await Tool.graph(at: Tool.root(root))
        for name in graph.dependencies.transitive(of: Package.Name(_unchecked: package)).sorted() {
            print(name)
        }
    }
}
