internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph topo`: topological order (dependencies first).
    struct Topo: Command.`Protocol`, Equatable {
        var root: Swift.String

        init(root: Swift.String = "") {
            self.root = root
        }
    }
}

extension Tool.Topo {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "topo",
            abstract: "Topological order (dependencies first)."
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
        do throws(Package.Graph.Error) {
            for name in try graph.order() {
                print(name)
            }
        } catch {
            throw .exit(code: 3, message: "package-graph: graph error: \(error)")
        }
    }
}
