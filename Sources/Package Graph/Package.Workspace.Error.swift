internal import Package_Manager

extension Package.Workspace {

    public enum Error: Swift.Error, Swift.Hashable {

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

extension Package.Workspace.Error {

    internal init(_ error: Package.Manager.Error, at directory: Path::Path) {
        self =
            switch error {
            case .execution(let cause):
                .subprocess("'\(directory.string)' \(cause)")

            case .command(let termination, let stderr), .build(let termination, _, let stderr):
                .manifest("'\(directory.string)' \(termination): \(Swift.String(decoding: stderr, as: UTF8.self))")

            case .output:
                .manifest(directory.string)

            case .manifest:
                .decoding(directory.string)

            case .state:
                .manifest("'\(directory.string)' unexpected resolved-state error")

            case .locked:
                .manifest("'\(directory.string)' unexpected workspace-lock error")

            case .timedOut:
                .manifest("'\(directory.string)' unexpected deadline error")

            case .manifestUnavailable(let directory):
                .manifest("'\(directory)' manifest unavailable")

            case .manifestChanged(let directory):
                .manifest("'\(directory)' manifest changed during evaluation")

            case .toolchain:
                .subprocess("'\(directory.string)' toolchain unavailable")
            }
    }
}
