extension Package.Trait {

    /// How a package uses a dependency that it requests traits of.
    public enum Use: Swift.Sendable, Swift.Hashable {

        /// No target that a product of the package builds uses a product of the dependency.
        case unused

        /// Every use of the dependency is conditioned on one of `traits` of the package, and the
        /// request is not.
        case guarded(by: Swift.Set<Swift.String>)
    }
}
