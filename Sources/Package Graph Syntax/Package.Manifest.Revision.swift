#if SwiftSyntax
    public import Package_Graph

    extension Package.Manifest {

        public struct Revision: Swift.Sendable, Swift.Hashable {

            public let source: Swift.String

            public let versioned: Cardinal

            public let removed: [Swift.String]

            public let conditioned: [Swift.String]

            public let unreached: [Swift.String]

            public init(
                source: Swift.String,
                versioned: Cardinal,
                removed: [Swift.String],
                conditioned: [Swift.String],
                unreached: [Swift.String]
            ) {
                self.source = source
                self.versioned = versioned
                self.removed = removed
                self.conditioned = conditioned
                self.unreached = unreached
            }
        }
    }
#endif
