extension Package.Workspace {

    public struct Configuration: Swift.Sendable, Swift.Hashable {

        /// How many folder levels below the root to search for packages, with the root at level zero.
        public var depth: Cardinal

        /// How many manifests load at a time. Zero loads one at a time.
        public var concurrency: Cardinal

        /// The `swift` executable that evaluates manifests; `nil` finds it on `PATH`.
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
