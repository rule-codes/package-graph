extension Package.Workspace {

    public enum Error: Swift.Error, Swift.Sendable, Swift.Hashable {

        case missing(Swift.String)

        case empty(Swift.String)

        case manifest(Swift.String)

        case decoding(Swift.String)

        case subprocess(Swift.String)
    }
}

extension Package.Workspace.Error {

    public var detail: Swift.String {
        switch self {
        case .missing(let detail), .empty(let detail), .manifest(let detail), .decoding(let detail),
            .subprocess(let detail):
            detail
        }
    }
}
