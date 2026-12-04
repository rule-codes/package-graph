extension Package.Graph {

    /// A query the graph cannot answer.
    public enum Error: Swift.Error, Swift.Sendable, Swift.Hashable {

        /// The graph has a dependency cycle, so it has no topological order. `cycles()` lists them.
        case cycle
    }
}
