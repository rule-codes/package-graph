internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph list`: list discovered packages.
    struct List: Command.`Protocol`, Equatable {
        var root: Swift.String

        init(root: Swift.String = "") {
            self.root = root
        }
    }
}

extension Tool.List {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "list",
            abstract: "List discovered packages."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(
                \.root,
                name: Tool.Label.root,
                help: .init(abstract: "Workspace root (default: the current folder).")
            )
        }
    }

    mutating func run() async throws(Command.Error) {
        let graph = try await Tool.graph(at: Tool.root(root))
        for name in graph.packages.sorted() {
            print(name)
        }
    }
}
