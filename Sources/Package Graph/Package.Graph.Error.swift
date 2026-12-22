extension Package.Graph {

    public enum Error: Swift.Error, Swift.Hashable {

        case cycle
    }
}
