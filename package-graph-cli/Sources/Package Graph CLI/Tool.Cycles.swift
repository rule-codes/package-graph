internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph cycles`: list dependency cycles.
    struct Cycles: Command.`Protocol`, Equatable {
        var root: Swift.String

        init(root: Swift.String = "") {
            self.root = root
        }
    }
}

extension Tool.Cycles {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "cycles",
            abstract: "List dependency cycles."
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
        let cycles = try await Tool.graph(at: Tool.root(root)).cycles()
        if cycles.isEmpty {
            print("(no cycles)")
        } else {
            for cycle in cycles {
                print(cycle.nodes.map { "\($0)" }.joined(separator: " -> "))
            }
        }
    }
}
