extension Package.Graph {

    public enum Error: Swift.Error, Swift.Sendable, Swift.Hashable {

        case cycle
    }
}
