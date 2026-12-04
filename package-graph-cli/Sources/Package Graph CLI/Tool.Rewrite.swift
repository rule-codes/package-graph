internal import Command
internal import File_System
internal import Package_Graph
internal import Package_Graph_Rewrite

extension Tool {

    /// `package-graph rewrite`: versions branch dependencies and drops root trait unions.
    struct Rewrite: Command.`Protocol`, Equatable {
        var root: Swift.String
        var depth: Swift.Int
        var version: Swift.String
        var organizations: Swift.String
        var write: Swift.Bool

        init(
            root: Swift.String = "",
            depth: Swift.Int = 3,
            version: Swift.String = "0.0.100",
            organizations: Swift.String = "",
            write: Swift.Bool = false
        ) {
            self.root = root
            self.depth = depth
            self.version = version
            self.organizations = organizations
            self.write = write
        }
    }
}

extension Tool.Rewrite {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "rewrite",
            abstract: "Version branch dependencies and drop root trait unions (dry run unless --write)."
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
            Command.Option(
                \.version,
                name: Tool.Label.version,
                help: .init(abstract: "The development version required with .upToNextMinor(from:) (default 0.0.100).")
            )
            Command.Option(
                \.organizations,
                name: Tool.Label.organizations,
                help: .init(
                    abstract: "The organizations to version, as the JSON array `institute organizations` prints (required)."
                )
            )
            Command.Flag(
                \.write,
                name: Tool.Label.write,
                help: .init(abstract: "Write the rewritten manifests; without it, only report.")
            )
        }
    }

    /// Prints one line per package it changes or cannot finish, and exits 1 when a manifest could
    /// not be evaluated, read or written, or when a branch dependency was left unreached.
    mutating func run() async throws(Command.Error) {
        guard let organizations = Package.Manifest.Rewrite.organizations(parsing: organizations) else {
            throw .exit(
                code: 64,
                message: "package-graph: --organizations must be a non-empty JSON array of organization names, "
                    + "as `institute organizations` prints"
            )
        }
        guard let required = Version.Semantic(parsing: version) else {
            throw .exit(code: 64, message: "package-graph: --version must be a semantic version, such as 0.0.100")
        }
        let root = try Tool.root(root)
        let loaded: (evaluations: [(directory: Path::Path, evaluation: Package.Manifest.Evaluation)], failures: [Path::Path])
        do throws(Package.Workspace.Error) {
            loaded = try await Package.Workspace.evaluations(at: root, configuration: .init(depth: Tool.count(depth)))
        } catch {
            throw Tool.failure(error)
        }
        let mismatches = Package.Trait.Mismatch.all(in: loaded.evaluations.map(\.evaluation))
        var problems = loaded.failures.count
        var totals = (packages: 0, versioned: Cardinal.zero, removed: 0, conditioned: 0, retained: 0)
        for failure in loaded.failures {
            print("not evaluated: \(failure.string)")
        }
        for (directory, evaluation) in loaded.evaluations {
            let plan = Package.Manifest.Rewrite(
                evaluation: evaluation,
                mismatches: mismatches,
                version: required,
                organizations: organizations
            )
            let path = directory / "Package.swift"
            let source: Swift.String
            do throws(File.System.Read.Full.Error) {
                source = Swift.String(decoding: try File(path).read.bytes(), as: Swift.UTF8.self)
            } catch {
                print("not read: \(path.string): \(error)")
                problems += 1
                continue
            }
            let revision = plan.apply(to: source)
            var notes: [Swift.String] = []
            if revision.versioned > .zero { notes.append("versioned \(revision.versioned)") }
            if !revision.removed.isEmpty { notes.append("removed \(revision.removed.sorted().joined(separator: ", "))") }
            if !revision.conditioned.isEmpty {
                notes.append("conditioned \(revision.conditioned.sorted().joined(separator: ", "))")
            }
            if !plan.retained.isEmpty {
                notes.append("left for a nested test package: \(plan.retained.sorted().joined(separator: ", "))")
            }
            if !revision.unreached.isEmpty {
                notes.append("UNREACHED \(revision.unreached.sorted().joined(separator: ", "))")
                problems += 1
            }
            if revision.source != source {
                totals.packages += 1
                if write {
                    do throws(File.System.Write.Atomic.Error) {
                        try File(path).write.atomic(revision.source)
                    } catch {
                        print("not written: \(path.string): \(error)")
                        problems += 1
                        continue
                    }
                }
            }
            totals.versioned += revision.versioned
            totals.removed += revision.removed.count
            totals.conditioned += revision.conditioned.count
            totals.retained += plan.retained.count
            if !notes.isEmpty {
                print("\(evaluation.name.underlying): \(notes.joined(separator: "; "))")
            }
        }
        print(
            "\(loaded.evaluations.count) packages, \(totals.packages) changed\(write ? "" : " (dry run)"), \(totals.versioned) versioned, \(totals.removed) removed, \(totals.conditioned) conditioned, \(totals.retained) left for nested test packages, \(problems) problems"
        )
        if problems > 0 {
            throw .exit(code: 1, message: nil)
        }
    }
}
