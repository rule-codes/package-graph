internal import Command
internal import File_System
internal import Package_Graph

/// The `package-graph` command, one case per subcommand.
internal enum Tool: Command.`Protocol`, Equatable {
    case list(List)
    case topo(Topo)
    case cycles(Cycles)
    case scc(SCC)
    case dot(Dot)
    case dependents(Dependents)
    case dependencies(Dependencies)
    case mismatches(Mismatches)
    case rewrite(Rewrite)
}

extension Tool {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "package-graph",
            abstract: "Inspect SwiftPM package dependency graphs."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "list",
                    help: .init(abstract: "List discovered packages."),
                    initial: { List() },
                    map: Self.list
                )
                Command.Subcommand.Case(
                    "topo",
                    help: .init(abstract: "Topological order (dependencies first)."),
                    initial: { Topo() },
                    map: Self.topo
                )
                Command.Subcommand.Case(
                    "cycles",
                    help: .init(abstract: "List dependency cycles."),
                    initial: { Cycles() },
                    map: Self.cycles
                )
                Command.Subcommand.Case(
                    "scc",
                    help: .init(abstract: "Strongly connected components."),
                    initial: { SCC() },
                    map: Self.scc
                )
                Command.Subcommand.Case(
                    "dot",
                    help: .init(abstract: "Emit GraphViz DOT."),
                    initial: { Dot() },
                    map: Self.dot
                )
                Command.Subcommand.Case(
                    "dependents-of",
                    help: .init(abstract: "List packages depending on <package>."),
                    initial: { Dependents() },
                    map: Self.dependents
                )
                Command.Subcommand.Case(
                    "dependencies-of",
                    help: .init(abstract: "List packages <package> depends on."),
                    initial: { Dependencies() },
                    map: Self.dependencies
                )
                Command.Subcommand.Case(
                    "trait-mismatches",
                    help: .init(abstract: "List trait requests the resolver never sees (swiftlang/swift-package-manager#10749)."),
                    initial: { Mismatches() },
                    map: Self.mismatches
                )
                Command.Subcommand.Case(
                    "rewrite",
                    help: .init(abstract: "Version branch dependencies and drop root trait unions (dry run unless --write)."),
                    initial: { Rewrite() },
                    map: Self.rewrite
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {
        switch self {
        case .list(var command):
            try await command.run()
            self = .list(command)

        case .topo(var command):
            try await command.run()
            self = .topo(command)

        case .cycles(var command):
            try await command.run()
            self = .cycles(command)

        case .scc(var command):
            try await command.run()
            self = .scc(command)

        case .dot(var command):
            try await command.run()
            self = .dot(command)

        case .dependents(var command):
            try await command.run()
            self = .dependents(command)

        case .dependencies(var command):
            try await command.run()
            self = .dependencies(command)

        case .mismatches(var command):
            try await command.run()
            self = .mismatches(command)

        case .rewrite(var command):
            try await command.run()
            self = .rewrite(command)
        }
    }
}

extension Tool {

    /// The workspace folder that `--root` names, or the current folder when it names none.
    static func root(_ argument: Swift.String) throws(Command.Error) -> Path::Path {
        let root = argument.isEmpty ? "." : argument
        do throws(Path::Path.Error) {
            return try Path::Path(root)
        } catch {
            throw .exit(code: 2, message: "package-graph: invalid root path '\(root)': \(error)")
        }
    }

    /// The graph of the packages under `root`.
    static func graph(at root: Path::Path) async throws(Command.Error) -> Package.Graph {
        do throws(Package.Workspace.Error) {
            return Package.Graph(try await Package.Workspace.discover(at: root))
        } catch {
            throw failure(error)
        }
    }

    /// The exit for a workspace that could not be discovered.
    static func failure(_ error: Package.Workspace.Error) -> Command.Error {
        .exit(code: 2, message: "package-graph: workspace error: \(error)")
    }

    /// `depth` as a count, with a negative depth as zero.
    static func count(_ depth: Swift.Int) -> Cardinal {
        Cardinal(Swift.UInt(Swift.max(0, depth)))
    }
}
