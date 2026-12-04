extension Package.Graph {

    /// The packages at one distance from the package a query starts from.
    public struct Wave: Swift.Sendable, Swift.Hashable {

        /// The distance, from 1 for the direct neighbors.
        public let depth: Cardinal

        public let packages: Swift.Set<Package.Name>

        public init(depth: Cardinal, packages: Swift.Set<Package.Name>) {
            self.depth = depth
            self.packages = packages
        }
    }
}
