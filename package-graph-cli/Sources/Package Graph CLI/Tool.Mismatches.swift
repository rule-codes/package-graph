internal import Command
internal import Package_Graph

extension Tool {

    /// `package-graph trait-mismatches`: the trait requests that SwiftPM's resolver never sees.
    struct Mismatches: Command.`Protocol`, Equatable {
        var root: Swift.String
        var depth: Swift.Int

        init(root: Swift.String = "", depth: Swift.Int = 3) {
            self.root = root
            self.depth = depth
        }
    }
}

extension Tool.Mismatches {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "trait-mismatches",
            abstract: "List trait requests the resolver never sees (swiftlang/swift-package-manager#10749)."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(
                \.root,
                name: Tool.Label.root,
                help: .init(abstract: "Workspace root (default: the current folder).")
            )
            Command.Option(
                \.depth,
                name: Tool.Label.search,
                help: .init(abstract: "How many directory levels below the root to search for packages (default 3).")
            )
        }
    }

    /// Prints one line per mismatch and exits 1 when any mismatch misses a dependency or any
    /// manifest could not be evaluated.
    mutating func run() async throws(Command.Error) {
        let root = try Tool.root(root)
        let evaluations: [Package.Manifest.Evaluation]
        let failures: [Path::Path]
        do throws(Package.Workspace.Error) {
            let loaded = try await Package.Workspace.evaluations(
                at: root,
                configuration: .init(depth: Tool.count(depth))
            )
            evaluations = loaded.evaluations.map(\.evaluation)
            failures = loaded.failures
        } catch {
            throw Tool.failure(error)
        }
        let mismatches = Package.Trait.Mismatch.all(in: evaluations)
        var missing = 0
        for mismatch in mismatches {
            let traits = mismatch.traits.map(\.name).joined(separator: ", ")
            let use: Swift.String
            switch mismatch.use {
            case .unused:
                use = "unused"

            case .guarded(let guards):
                use = "used only under \(guards.sorted().joined(separator: ", "))"
            }
            let consequences: Swift.String
            switch mismatch.consequences {
            case nil:
                consequences = "dependency not in workspace"

            case let identities? where identities.isEmpty:
                consequences = "misses nothing"

            case let identities?:
                missing += 1
                consequences = "misses \(identities.map(\.underlying).joined(separator: ", "))"
            }
            print("\(mismatch.package.underlying) -> \(mismatch.dependency.underlying) [\(traits)]: \(use); \(consequences)")
        }
        for failure in failures {
            print("not evaluated: \(failure.string)")
        }
        print(
            "\(evaluations.count) packages, \(failures.count) not evaluated, \(mismatches.count) mismatches, \(missing) that miss a dependency"
        )
        if missing > 0 || !failures.isEmpty {
            throw .exit(code: 1, message: nil)
        }
    }
}
