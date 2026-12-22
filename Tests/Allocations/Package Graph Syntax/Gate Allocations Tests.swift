#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Package_Graph_Syntax
    import Testing

    extension Allocations {
        @Test
        func `Package.Trait.Gate.init(source:) costs what parsing the source costs`() {
            Self.record("Package.Trait.Gate.init(source:)", expected: 14) {
                Benchmark.consume(Package.Trait.Gate(source: "a"))
            }
        }
    }
#endif
