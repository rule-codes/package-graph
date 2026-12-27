import Product_Macro

extension Package.Trait {

    @Memberwise
    public struct Rewrite: Swift.Sendable, Swift.Hashable {

        public let version: Version.Semantic?

        public let organizations: Swift.Set<Swift.String>

        @Default([])
        public let removals: Swift.Set<Swift.String>

        @Default([:])
        public let conditions: [Swift.String: [Swift.String: Swift.Set<Swift.String>]]

        @Default([])
        public let retained: Swift.Set<Swift.String>
    }
}

extension Package.Trait.Rewrite {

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

extension Package.Trait.Rewrite {

    public static func organizations(parsing json: Swift.String) -> Swift.Set<Swift.String>? {
        let text = trimmed(Substring(json))
        guard text.first == "[", text.last == "]" else { return nil }
        let body = trimmed(text.dropFirst().dropLast())
        guard !body.isEmpty else { return nil }
        var organizations: Swift.Set<Swift.String> = []
        var rest = body
        repeat {
            let quoted = trimmed(rest.prefix { $0 != "," })
            guard quoted.first == "\"", quoted.last == "\"" else { return nil }
            let name = quoted.dropFirst().dropLast()
            guard !name.isEmpty,
                name.allSatisfy({ ($0.isLetter && $0.isLowercase) || $0.isNumber || $0 == "-" })
            else { return nil }
            organizations.insert(Swift.String(name))
            rest = rest.drop { $0 != "," }
        } while rest.popFirst() != nil
        return organizations
    }

    private static func trimmed(_ text: Swift.Substring) -> Swift.Substring {
        var trimmed = text.drop(while: \.isWhitespace)
        while trimmed.last?.isWhitespace == true {
            trimmed = trimmed.dropLast()
        }
        return trimmed
    }
}
