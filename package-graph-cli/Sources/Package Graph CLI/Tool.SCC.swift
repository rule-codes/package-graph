internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph scc`: strongly connected components.
    struct SCC: Command.`Protocol`, Equatable {
        var root: Swift.String

        init(root: Swift.String = "") {
            self.root = root
        }
    }
}

extension Tool.SCC {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "scc",
            abstract: "Strongly connected components."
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
        for component in try await Tool.graph(at: Tool.root(root)).components() {
            print(component.map { "\($0)" }.sorted().joined(separator: ", "))
        }
    }
}
