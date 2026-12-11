extension Package.Workspace {

    public struct Configuration: Swift.Sendable, Swift.Hashable {

        public var depth: Cardinal

        public var concurrency: Cardinal

        public var executable: Path::Path?

        public init(
            depth: Cardinal = 2,
            concurrency: Cardinal = 8,
            executable: Path::Path? = nil
        ) {
            self.depth = depth
            self.concurrency = concurrency
            self.executable = executable
        }
    }
}
