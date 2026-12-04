extension Package.Workspace {

    /// Why a workspace could not be discovered. Each case carries a detail for people to read.
    public enum Error: Swift.Error, Swift.Sendable, Swift.Hashable {

        /// The root is not a directory that can be read.
        case missing(Swift.String)

        /// No folder within the search depth holds a `Package.swift`.
        case empty(Swift.String)

        /// A manifest could not be evaluated.
        case manifest(Swift.String)

        /// The manifest's JSON could not be decoded.
        case decoding(Swift.String)

        /// The `swift` process could not be run.
        case subprocess(Swift.String)
    }
}

extension Package.Workspace.Error {

    /// The detail the case carries.
    public var detail: Swift.String {
        switch self {
        case .missing(let detail), .empty(let detail), .manifest(let detail), .decoding(let detail),
            .subprocess(let detail):
            detail
        }
    }
}
