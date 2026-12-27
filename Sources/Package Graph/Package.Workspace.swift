internal import File_System
private import Package_Manager
private import Package_Manager_Model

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
        guard entries(of: root) != nil else {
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

    public static func evaluations(
        at root: Path::Path,
        configuration: Configuration = .init()
    ) async throws(Self.Error) -> (
        evaluations: [(directory: Path::Path, evaluation: Package.Manifest.Evaluation)],
        failures: [Path::Path]
    ) {
        guard entries(of: root) != nil else {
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

    private static func entries(of directory: Path::Path) -> [File.Directory.Entry]? {
        do throws(File.Directory.Contents.Error) {
            return try File.Directory(directory).entries()
        } catch {
            return nil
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

            guard depth < limit, let entries = entries(of: current) else { continue }

            for entry in entries where entry.type == .directory {
                guard let nameString = Swift.String(entry.name),
                    !nameString.hasPrefix("."),
                    let path = entry.validPath
                else { continue }

                queue.append((path, depth.add.saturating(.one)))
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
            throw Self.Error(error, at: directory)
        }
    }

    private static func load<Loaded: Swift.Sendable>(
        _ directories: [Path::Path],
        configuration: Configuration,
        with body: @escaping @Sendable (Package.Manager, File.Directory) throws(Package.Manager.Error) -> Loaded
    ) async throws(Self.Error) -> [Loaded] {
        let executable = configuration.executable?.string ?? Package.Manager.launcher
        let bound = Swift.max(.one, configuration.concurrency)
        var results: [Loaded] = []
        results.reserveCapacity(directories.count)
        var rest = directories[...]
        while !rest.isEmpty {
            let chunk = rest.prefix(bound)
            results.append(contentsOf: try await load(chunk, executable: executable, with: body))
            rest = rest.dropFirst(bound)
        }
        return results
    }

    private static func load<Loaded: Swift.Sendable>(
        _ chunk: Swift.ArraySlice<Path::Path>,
        executable: Swift.String,
        with body: @escaping @Sendable (Package.Manager, File.Directory) throws(Package.Manager.Error) -> Loaded
    ) async throws(Self.Error) -> [Loaded] {
        let indexed = await withTaskGroup(of: (Swift.Int, Swift.Result<Loaded, Self.Error>).self) { group in
            for (offset, directory) in chunk.enumerated() {
                group.addTask {
                    let result = Swift.Result { () throws(Self.Error) in
                        try load(directory, executable: executable, with: body)
                    }
                    return (offset, result)
                }
            }
            var indexed: [(Swift.Int, Swift.Result<Loaded, Self.Error>)] = []
            indexed.reserveCapacity(chunk.count)
            for await pair in group {
                indexed.append(pair)
            }
            return indexed
        }
        return try values(of: indexed)
    }

    private static func values<Loaded>(
        of indexed: [(Swift.Int, Swift.Result<Loaded, Self.Error>)]
    ) throws(Self.Error) -> [Loaded] {
        var loaded: [Loaded] = []
        loaded.reserveCapacity(indexed.count)
        for (_, result) in indexed.sorted(by: { $0.0 < $1.0 }) {
            switch result {
            case .success(let value): loaded.append(value)
            case .failure(let error): throw error
            }
        }
        return loaded
    }
}

extension Package.Workspace: Swift.Equatable {}
extension Package.Workspace: Swift.Hashable {}
