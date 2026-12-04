internal import Command

extension Tool {

    /// The names of the options the subcommands share.
    enum Label {}
}

extension Tool.Label {
    static let root: Argument.Name = .long(Argument.Name.Long(_unchecked: "root"))
    static let depth: Argument.Name = .long(Argument.Name.Long(_unchecked: "depth"))
    static let search: Argument.Name = .long(Argument.Name.Long(_unchecked: "search-depth"))
    static let version: Argument.Name = .long(Argument.Name.Long(_unchecked: "version"))
    static let write: Argument.Name = .long(Argument.Name.Long(_unchecked: "write"))
    static let organizations: Argument.Name = .long(Argument.Name.Long(_unchecked: "organizations"))
}
