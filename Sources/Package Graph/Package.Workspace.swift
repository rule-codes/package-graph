internal import File_System
private import Package_Manager

extension Package {

    public struct Workspace: ~Copyable, Swift.Sendable {

        public let root: Path::Path

        public let manifests: [Package.Manifest]

        public init(root: Path::Path, manifests: [Package.Manifest]) {
            self.root = root
            self.manifests = manifests
        }
    }
}

extension Package.Workspace {

    public static func discover(
        at root: Path::Path,
        configuration: Configuration = .init()
    ) async throws(Self.Error) -> Self {
        guard directoryExists(at: root) else {
            throw .missing(root.string)
        }

        let packageDirectories = directories(under: root, depth: configuration.depth)

        guard !packageDirectories.isEmpty else {
            throw .empty("no Package.swift found within depth \(configuration.depth) of \(root.string)")
        }

        let manifests = try await load(
            packageDirectories,
            configuration: configuration,
            with: { manager, directory throws(Package.Manager.Error) in
                try manager.manifest(at: directory)
            }
        )

        return Package.Workspace(root: root, manifests: manifests)
    }

    /// The trait-aware evaluation of every package under `root`, found as `discover` finds them,
    /// each with its package directory, and the directories whose manifest could not be evaluated.
    ///
    /// Unlike `discover`, one manifest that fails to evaluate does not fail the rest: an audit
    /// reports it instead, so that a clean result cannot hide packages it never read.
    public static func evaluations(
        at root: Path::Path,
        configuration: Configuration = .init()
    ) async throws(Self.Error) -> (
        evaluations: [(directory: Path::Path, evaluation: Package.Manifest.Evaluation)],
        failures: [Path::Path]
    ) {
        guard directoryExists(at: root) else {
            throw .missing(root.string)
        }
        let packageDirectories = directories(under: root, depth: configuration.depth)
        guard !packageDirectories.isEmpty else {
            throw .empty("no Package.swift found within depth \(configuration.depth) of \(root.string)")
        }
        let results = try await load(
            packageDirectories,
            configuration: configuration,
            with: { manager, directory throws(Package.Manager.Error) in
                Swift.Result { () throws(Package.Manager.Error) in try manager.evaluation(at: directory) }
            }
        )
        var evaluations: [(directory: Path::Path, evaluation: Package.Manifest.Evaluation)] = []
        var failures: [Path::Path] = []
        for (directory, result) in Swift.zip(packageDirectories, results) {
            switch result {
            case .success(let evaluation): evaluations.append((directory, evaluation))
            case .failure: failures.append(directory)
            }
        }
        return (evaluations, failures)
    }
}

extension Package.Workspace {

    private static func directoryExists(at path: Path::Path) -> Swift.Bool {
        do throws(File.Directory.Contents.Error) {
            _ = try File.Directory(path).entries()
            return true
        } catch {
            return false
        }
    }

    private static func hasManifest(in directory: Path::Path) -> Swift.Bool {
        File.System.Stat.isFile(at: directory / "Package.swift")
    }

    private static func directories(under root: Path::Path, depth limit: Cardinal) -> [Path::Path] {
        var found: [Path::Path] = []
        var queue: [(path: Path::Path, depth: Cardinal)] = [(root, .zero)]

        while !queue.isEmpty {
            let (current, depth) = queue.removeFirst()

            if hasManifest(in: current) {
                found.append(current)
                continue
            }

            guard depth < limit else { continue }

            let entries: [File.Directory.Entry]
            do throws(File.Directory.Contents.Error) {
                entries = try File.Directory(current).entries()
            } catch {
                continue
            }

            for entry in entries where entry.type == .directory {
                guard let nameString = Swift.String(entry.name),
                    !nameString.hasPrefix(".")
                else { continue }

                let component: File.Path.Component
                do throws(Path::Path.Component.Error) {
                    component = try entry.name.asPathComponent()
                } catch {
                    continue
                }
                queue.append((current / component, depth + .one))
            }
        }
        return found
    }
}

extension Package.Workspace {

    private static func load<Loaded>(
        _ directory: Path::Path,
        executable: Swift.String,
        with body: (Package.Manager, File.Directory) throws(Package.Manager.Error) -> Loaded
    ) throws(Self.Error) -> Loaded {
        do throws(Package.Manager.Error) {
            return try body(Package.Manager(executable: executable), File.Directory(directory))
        } catch {
            throw Self.error(error, at: directory)
        }
    }

    private static func error(_ error: Package.Manager.Error, at directory: Path::Path) -> Self.Error {
        switch error {
        case .execution:
            .subprocess(directory.string)

        case .command(let termination, let stderr):
            .manifest("'\(directory.string)' \(termination): \(Swift.String(decoding: stderr, as: UTF8.self))")

        case .output:
            .manifest(directory.string)

        case .manifest:
            .decoding(directory.string)

        case .build:
            .manifest("'\(directory.string)' unexpected build error")

        case .state:
            .manifest("'\(directory.string)' unexpected resolved-state error")

        case .locked:
            .manifest("'\(directory.string)' unexpected workspace-lock error")

        case .timedOut:
            .manifest("'\(directory.string)' unexpected deadline error")

        case .manifestUnavailable(let directory):
            .manifest("'\(directory)' manifest unavailable")

        case .manifestChanged(let directory):
            .manifest("'\(directory)' manifest changed during evaluation")

        case .toolchain:
            .subprocess("'\(directory.string)' toolchain unavailable")
        }
    }

    /// `body` applied to every directory, at most `configuration.concurrency` at a time and at least one, in the
    /// order of `directories`.
    private static func load<Loaded: Swift.Sendable>(
        _ directories: [Path::Path],
        configuration: Configuration,
        with body: @escaping @Sendable (Package.Manager, File.Directory) throws(Package.Manager.Error) -> Loaded
    ) async throws(Self.Error) -> [Loaded] {
        let executable = configuration.executable?.string ?? Package.Manager.launcher
        let bound = Swift.max(1, Swift.Int(clamping: configuration.concurrency))
        var results: [Loaded] = []
        var index = directories.startIndex
        while index < directories.endIndex {
            let upper = Swift.min(index + bound, directories.endIndex)
            let chunk = Swift.Array(directories[index..<upper])
            results.append(contentsOf: try await load(chunk, executable: executable, with: body))
            index = upper
        }
        return results
    }

    private static func load<Loaded: Swift.Sendable>(
        _ chunk: [Path::Path],
        executable: Swift.String,
        with body: @escaping @Sendable (Package.Manager, File.Directory) throws(Package.Manager.Error) -> Loaded
    ) async throws(Self.Error) -> [Loaded] {
        do {
            return try await withThrowingTaskGroup(of: (Swift.Int, Loaded).self) { group in
                for (offset, directory) in chunk.enumerated() {
                    group.addTask {
                        (offset, try load(directory, executable: executable, with: body))
                    }
                }
                var indexed: [(Swift.Int, Loaded)] = []
                for try await pair in group {
                    indexed.append(pair)
                }
                indexed.sort { $0.0 < $1.0 }
                return indexed.map { $0.1 }
            }
        } catch let error as Self.Error {
            throw error
        } catch is CancellationError {
            throw .subprocess("concurrent manifest load cancelled")
        } catch {
            throw .subprocess("unexpected error during concurrent manifest load: \(error)")
        }
    }
}
