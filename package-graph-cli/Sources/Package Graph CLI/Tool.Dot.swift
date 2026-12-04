internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph dot`: emit GraphViz DOT.
    struct Dot: Command.`Protocol`, Equatable {
        var root: Swift.String

        init(root: Swift.String = "") {
            self.root = root
        }
    }
}

extension Tool.Dot {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "dot",
            abstract: "Emit GraphViz DOT."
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
        print(try await Tool.graph(at: Tool.root(root)).dot())
    }
}
