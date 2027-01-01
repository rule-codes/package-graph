#if !os(Windows)
    import Environment
    import File_System
    import Path
    import Standard_Library_Extensions_Test_Support
    import Testing

    import Package_Graph

    @Suite(.hang)
    struct `Package.Workspace Tests` {}

    extension `Package.Workspace Tests` {

        private func within(_ body: (Path::Path) async throws -> Void) async throws {
            let environment = Environment.Snapshot.current()
            let base = try Path::Path(environment["TMPDIR"] ?? "/tmp")
            let suffix = Swift.String(Swift.Int.random(in: 0...Swift.Int.max), radix: 36)
            let root = base / Path::Path.Component(unchecked: "package-graph-workspace-\(suffix)")
            try File.Directory(root).create.recursive()
            let outcome: Swift.Result<Void, any Swift.Error>
            do throws(any Swift.Error) { outcome = .success(try await body(root)) } catch { outcome = .failure(error) }
            try File.Directory(root).delete.recursive()
            try outcome.get()
        }

        private func write(_ answer: Swift.String?, at directory: Path::Path) throws {
            try File.Directory(directory).create.recursive()
            try File(directory / "Package.swift").write.atomic("// swift-tools-version: 6.4\n")
            try File(directory / "dump-package").write.atomic("")
            if let answer { try File(directory / "package").write.atomic(answer) }
        }

        private func manifest(_ name: Swift.String) -> Swift.String {
            #"{"name":"\#(name)","toolsVersion":{"_version":"6.4.0"},"dependencies":[]}"#
        }

        private func answeringWithTheFilePackage(
            depth: Cardinal = 2,
            concurrency: Cardinal = 8
        ) -> Package.Workspace.Configuration {
            .init(depth: depth, concurrency: concurrency, executable: "/bin/cat")
        }

        @Test(arguments: [0, 1, 2, 3, 8, Cardinal.max])
        func `every manifest is loaded once, whatever the number at a time`(concurrency: Cardinal) async throws {
            try await within { root in
                for name in ["a", "b", "c", "d", "e"] {
                    try write(manifest(name), at: root / Path::Path.Component(unchecked: name))
                }

                let workspace = try await Package.Workspace.discover(
                    at: root,
                    configuration: answeringWithTheFilePackage(concurrency: concurrency)
                )

                #expect(workspace.root == root)
                #expect(workspace.manifests.map(\.name.underlying).sorted() == ["a", "b", "c", "d", "e"])
            }
        }

        @Test(arguments: [(0, []), (1, ["one"]), (2, ["one", "two"]), (3, ["one", "three", "two"])] as [(Cardinal, [Swift.String])])
        func `packages are found down to the depth, and none in a hidden folder or inside a package`(
            depth: Cardinal,
            names: [Swift.String]
        ) async throws {
            try await within { root in
                try write(manifest("one"), at: root / "one")
                try write(manifest("inner"), at: root / "one" / "inner")
                try write(manifest("two"), at: root / "group" / "two")
                try write(manifest("three"), at: root / "group" / "deeper" / "three")
                try write(manifest("hidden"), at: root / ".hidden")
                let configuration = answeringWithTheFilePackage(depth: depth)

                guard !names.isEmpty else {
                    let expected = Package.Workspace.Error.empty("no Package.swift found within depth \(depth) of \(root.string)")
                    await #expect(throws: expected) {
                        _ = try await Package.Workspace.discover(at: root, configuration: configuration)
                    }
                    await #expect(throws: expected) {
                        _ = try await Package.Workspace.evaluations(at: root, configuration: configuration)
                    }
                    return
                }
                let workspace = try await Package.Workspace.discover(at: root, configuration: configuration)

                #expect(workspace.manifests.map(\.name.underlying).sorted() == names)
            }
        }

        @Test
        func `a root that is a package is the whole workspace`() async throws {
            try await within { root in
                try write(manifest("root"), at: root)
                try write(manifest("inner"), at: root / "inner")

                let workspace = try await Package.Workspace.discover(
                    at: root,
                    configuration: answeringWithTheFilePackage(depth: 0)
                )

                #expect(workspace.manifests.map(\.name.underlying) == ["root"])
            }
        }

        @Test
        func `evaluations keep each directory with its own evaluation`() async throws {
            try await within { root in
                try write(manifest("first"), at: root / "a")
                try write(nil, at: root / "b")
                try write(manifest("third"), at: root / "c")

                let result = try await Package.Workspace.evaluations(
                    at: root,
                    configuration: answeringWithTheFilePackage(concurrency: 2)
                )
                let found = result.evaluations.map { "\($0.directory.string) \($0.evaluation.name.underlying)" }

                #expect(found.sorted() == ["\(root.string)/a first", "\(root.string)/c third"])
                #expect(result.failures.map(\.string) == ["\(root.string)/b"])
            }
        }

        @Test
        func `an answer that comes late still belongs to its directory`() async throws {
            try await within { root in
                let names = (0..<8).map { "p\($0)" }
                for (offset, name) in names.enumerated() {
                    let late = Swift.String(repeating: " ", count: offset.isMultiple(of: 2) ? 1_000_000 : 0)
                    try write(manifest(name) + late, at: root / Path::Path.Component(unchecked: name))
                }

                let result = try await Package.Workspace.evaluations(at: root, configuration: answeringWithTheFilePackage())
                let found = result.evaluations.map { "\($0.directory.string) \($0.evaluation.name.underlying)" }

                #expect(found.sorted() == names.map { "\(root.string)/\($0) \($0)" })
            }
        }

        @Test
        func `evaluations of a missing root throw missing`() async throws {
            try await within { root in
                let absent = root / "absent"
                await #expect(throws: Package.Workspace.Error.missing(absent.string)) {
                    _ = try await Package.Workspace.evaluations(at: absent)
                }
            }
        }

        @Test
        func `a manifest that gives no text, no JSON or no answer names its directory`() async throws {
            try await within { root in
                let silent = root / "silent"
                let garbled = root / "garbled"
                let failing = root / "failing"
                try write("", at: silent)
                try write("not JSON", at: garbled)
                try write(nil, at: failing)
                let configuration = answeringWithTheFilePackage()

                await #expect(throws: Package.Workspace.Error.manifest(silent.string)) {
                    _ = try await Package.Workspace.discover(at: silent, configuration: configuration)
                }
                await #expect(throws: Package.Workspace.Error.decoding(garbled.string)) {
                    _ = try await Package.Workspace.discover(at: garbled, configuration: configuration)
                }
                await #expect {
                    _ = try await Package.Workspace.discover(at: failing, configuration: configuration)
                } throws: { error in
                    guard case .manifest(let detail)? = error as? Package.Workspace.Error else { return false }
                    return detail.hasPrefix("'\(failing.string)' exited(code: 1): ") && detail.contains("package")
                }
            }
        }

        @Test
        func `an executable that is not there is a failed subprocess`() async throws {
            try await within { root in
                try write(manifest("root"), at: root)
                let configuration = Package.Workspace.Configuration(executable: root / "absent")
                await #expect {
                    _ = try await Package.Workspace.discover(at: root, configuration: configuration)
                } throws: { error in
                    guard case .subprocess(let detail) = error as? Package.Workspace.Error else { return false }
                    return detail.hasPrefix("'\(root.string)' ")
                }
            }
        }
    }
#endif
