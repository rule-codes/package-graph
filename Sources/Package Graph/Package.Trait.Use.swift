extension Package.Trait {

    public enum Use: Swift.Sendable, Swift.Hashable {

        case unused

        case guarded(by: Swift.Set<Swift.String>)
    }
}
