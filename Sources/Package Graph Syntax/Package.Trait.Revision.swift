#if SwiftSyntax
    public import Package_Graph
    import Product_Macro

    extension Package.Trait {

        @Memberwise
        public struct Revision: Swift.Sendable, Swift.Hashable {

            public let source: Swift.String

            public let versioned: Cardinal

            public let removed: [Swift.String]

            public let conditioned: [Swift.String]

            public let unreached: [Swift.String]
        }
    }
#endif
