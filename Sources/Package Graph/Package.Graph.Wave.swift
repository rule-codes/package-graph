extension Package.Graph {

    public struct Wave: Swift.Sendable, Swift.Hashable {

        public let depth: Cardinal

        public let packages: Swift.Set<Package.Name>

        public init(depth: Cardinal, packages: Swift.Set<Package.Name>) {
            self.depth = depth
            self.packages = packages
        }
    }
}
