#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Package_Graph_Syntax
    import Testing

    extension Allocations {
        @Test
        func `Package.Trait.Rewrite.apply(to:) costs what parsing, rewriting and reading the source cost`() {
            let rewrite = Package.Trait.Rewrite(
                version: Version.Semantic(major: 0, minor: 0, patch: 100),
                organizations: ["o"],
                removals: ["b"],
                conditions: ["a": ["T": ["U"]]]
            )
            let source = #"[.package(url: "https://github.com/o/a.git", branch: "main", traits: ["T"]), .package(path: "b")]"#
            Self.record("Package.Trait.Rewrite.apply(to:)", expected: 327) {
                Benchmark.consume(rewrite.apply(to: source))
            }
        }
    }
#endif
