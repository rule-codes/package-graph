#if SwiftSyntax
    public import Package_Graph
    public import SwiftSyntax
    internal import SwiftParser

    extension Package.Trait {

        public enum Gate: Swift.Sendable, Swift.Hashable {

            case none

            case gated(Swift.Set<Swift.String>)

            case open
        }
    }

    extension Package.Trait.Gate {

        public init(statements: CodeBlockItemListSyntax) {
            var identifiers: Swift.Set<Swift.String> = []
            var content = false
            for statement in statements {
                if statement.item.as(ImportDeclSyntax.self) != nil { continue }
                content = true
                guard let conditional = statement.item.as(IfConfigDeclSyntax.self),
                    let condition = conditional.clauses.first?.condition
                else {
                    self = .open
                    return
                }
                var negated = false
                for token in condition.tokens(viewMode: .sourceAccurate) {
                    if case .prefixOperator("!") = token.tokenKind {
                        negated = true
                        continue
                    }
                    if case .identifier(let name) = token.tokenKind, !negated { identifiers.insert(name) }
                    negated = false
                }
            }
            self = content ? .gated(identifiers) : .none
        }

        public init(source: Swift.String) {
            self.init(statements: Parser.parse(source: source).statements)
        }
    }

    extension Package.Trait.Gate {

        public static func traits(
            of gates: some Swift.Sequence<Self>,
            declared: Swift.Set<Swift.String>
        ) -> Swift.Set<Swift.String> {
            var common: Swift.Set<Swift.String>?
            for gate in gates {
                switch gate {
                case .none: continue
                case .open: return []
                case .gated(let identifiers): common = (common ?? identifiers).intersection(identifiers)
                }
            }
            return (common ?? []).intersection(declared)
        }
    }
#endif
