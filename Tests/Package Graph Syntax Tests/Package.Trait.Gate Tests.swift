#if SwiftSyntax
    import Testing

    import Package_Graph_Syntax

    enum `Package.Trait.Gate Tests` {}

    extension `Package.Trait.Gate Tests` {
        @Suite
        struct `Package.Trait.Gate` {}
    }

    extension `Package.Trait.Gate Tests`.`Package.Trait.Gate` {

        @Test
        func `a file wholly behind an if is gated by every identifier of its first condition`() {
            let gate = Package.Trait.Gate(
                source: """
                    import Alpha
                    #if Either && canImport(Embedded)
                        struct Reply {}
                    #else
                        #if HTTP
                            struct Other {}
                        #endif
                    #endif
                    """
            )
            #expect(gate == .gated(["Either", "canImport", "Embedded"]))
        }

        @Test
        func `a file of imports only does not count`() {
            #expect(Package.Trait.Gate(source: "import Alpha\n") == .none)
            #expect(Package.Trait.Gate(source: "") == .none)
        }

        @Test
        func `a file with content outside an if is open`() {
            #expect(Package.Trait.Gate(source: "struct Open {}\n#if Either\nstruct Reply {}\n#endif\n") == .open)
        }

        @Test
        func `a negated trait does not gate a file`() {
            #expect(Package.Trait.Gate(source: "#if !Either\nstruct Reply {}\n#endif\n") == .gated([]))
            #expect(Package.Trait.Gate(source: "#if Socket && !AsyncHTTPClient && os(Linux)\nstruct Reply {}\n#endif\n") == .gated(["Socket", "os", "Linux"]))
        }

        @Test
        func `a target is behind the traits common to its files and declared by its package`() {
            #expect(
                Package.Trait.Gate.traits(
                    of: [.gated(["Either", "Embedded"]), .none, .gated(["Either"])],
                    declared: ["Either", "HTTP"]
                ) == ["Either"]
            )
        }

        @Test
        func `a target with one open file is behind no trait`() {
            #expect(Package.Trait.Gate.traits(of: [.gated(["Either"]), .open], declared: ["Either"]) == [])
        }

        @Test
        func `a target of imports only is behind no trait`() {
            #expect(Package.Trait.Gate.traits(of: [.none, .none], declared: ["Either"]) == [])
        }
    }
#endif
