extension Package.Manifest {

    public struct Rewrite: Swift.Sendable, Swift.Hashable {

        public let version: Version.Semantic?

        public let organizations: Swift.Set<Swift.String>

        public let removals: Swift.Set<Swift.String>

        public let conditions: [Swift.String: [Swift.String: Swift.Set<Swift.String>]]

        public let retained: Swift.Set<Swift.String>

        public init(
            version: Version.Semantic?,
            organizations: Swift.Set<Swift.String>,
            removals: Swift.Set<Swift.String> = [],
            conditions: [Swift.String: [Swift.String: Swift.Set<Swift.String>]] = [:],
            retained: Swift.Set<Swift.String> = []
        ) {
            self.version = version
            self.organizations = organizations
            self.removals = removals
            self.conditions = conditions
            self.retained = retained
        }
    }
}

extension Package.Manifest.Rewrite {

    public init(
        evaluation: Package.Manifest.Evaluation,
        mismatches: [Package.Trait.Mismatch],
        version: Version.Semantic?,
        organizations: Swift.Set<Swift.String>
    ) {
        var referenced: Swift.Set<Swift.String> = []
        let local = Swift.Set(evaluation.targets.map(\.name.underlying))
        for target in evaluation.targets {
            for dependency in target.dependencies {
                switch dependency {
                case .product(_, let package):
                    referenced.insert(package.underlying.lowercased())

                case .byName(let name) where !local.contains(name):
                    referenced.insert(name.lowercased())

                case .target, .byName:
                    continue
                }
            }
        }
        var removals: Swift.Set<Swift.String> = []
        var retained: Swift.Set<Swift.String> = []
        var conditions: [Swift.String: [Swift.String: Swift.Set<Swift.String>]] = [:]
        for mismatch in mismatches where mismatch.package == evaluation.name {
            let identity = mismatch.dependency.underlying.lowercased()
            switch mismatch.use {
            case .unused where referenced.contains(identity):
                retained.insert(identity)

            case .unused:
                removals.insert(identity)

            case .guarded(let guards):
                for trait in mismatch.traits where trait.name != "default" {
                    conditions[identity, default: [:]][trait.name] = guards
                }
            }
        }
        self.init(
            version: version,
            organizations: organizations,
            removals: removals,
            conditions: conditions,
            retained: retained
        )
    }
}

extension Package.Manifest.Rewrite {

    public static func organizations(parsing json: Swift.String) -> Swift.Set<Swift.String>? {
        let text = trimmed(json[...])
        guard text.first == "[", text.last == "]" else { return nil }
        let body = trimmed(text.dropFirst().dropLast())
        guard !body.isEmpty else { return nil }
        var organizations: Swift.Set<Swift.String> = []
        var rest = body
        while true {
            let comma = rest.firstIndex(of: ",") ?? rest.endIndex
            let quoted = trimmed(rest[..<comma])
            guard quoted.count >= 2, quoted.first == "\"", quoted.last == "\"" else { return nil }
            let name = quoted.dropFirst().dropLast()
            guard !name.isEmpty,
                name.allSatisfy({ ($0.isLetter && $0.isLowercase) || $0.isNumber || $0 == "-" })
            else { return nil }
            organizations.insert(Swift.String(name))
            guard comma < rest.endIndex else { break }
            rest = rest[rest.index(after: comma)...]
        }
        return organizations
    }

    private static func trimmed(_ text: Swift.Substring) -> Swift.Substring {
        var start = text.startIndex
        var end = text.endIndex
        while start < end, text[start].isWhitespace {
            start = text.index(after: start)
        }
        while start < end, text[text.index(before: end)].isWhitespace {
            end = text.index(before: end)
        }
        return text[start..<end]
    }
}
