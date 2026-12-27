#if SwiftSyntax
    public import Package_Graph
    internal import SwiftParser
    internal import SwiftSyntax

    extension Package.Trait.Rewrite {

        public func apply(to source: Swift.String) -> Package.Trait.Revision {
            let rewriter = Rewriter(self)
            let rewritten = rewriter.rewrite(Parser.parse(source: source))
            let census = Census(organizations: self.organizations)
            census.walk(rewritten)
            return Package.Trait.Revision(
                source: rewritten.description,
                versioned: rewriter.versioned,
                removed: rewriter.removed,
                conditioned: rewriter.conditioned,
                unreached: census.unreached
            )
        }
    }

    extension Package.Trait.Rewrite {

        fileprivate struct Declaration {
            let call: FunctionCallExprSyntax

            let identity: Swift.String

            let organization: Swift.String?

            init?(_ expression: ExprSyntax) {
                guard let call = expression.as(FunctionCallExprSyntax.self),
                    let member = call.calledExpression.as(MemberAccessExprSyntax.self),
                    member.declName.baseName.text == "package"
                else { return nil }
                guard
                    let location = call.arguments.first(where: {
                        ["url", "path"].contains($0.label?.text)
                    }),
                    let literal = location.expression.as(StringLiteralExprSyntax.self),
                    let text = literal.representedLiteralValue
                else { return nil }
                var components = text.split(separator: "/").map(Swift.String.init)
                guard var last = components.popLast() else { return nil }
                if last.hasSuffix(".git") { last = Swift.String(last.dropLast(4)) }
                self.call = call
                self.identity = last.lowercased()
                self.organization =
                    location.label?.text == "url"
                    ? components.drop { $0 != "github.com" }.dropFirst().first
                    : nil
            }
        }

        fileprivate final class Rewriter: SyntaxRewriter {
            let plan: Package.Trait.Rewrite
            var versioned: Cardinal = .zero
            var removed: [Swift.String] = []
            var conditioned: [Swift.String] = []

            init(_ plan: Package.Trait.Rewrite) {
                self.plan = plan
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: ArrayElementListSyntax) -> ArrayElementListSyntax {
                var kept: [ArrayElementSyntax] = []
                kept.reserveCapacity(node.count)
                for element in node {
                    if let declaration = Declaration(element.expression),
                        self.plan.removals.contains(declaration.identity)
                    {
                        self.removed.append(declaration.identity)
                        continue
                    }
                    kept.append(element)
                }
                return super.visit(ArrayElementListSyntax(kept))
            }

            override func visit(_ node: FunctionCallExprSyntax) -> ExprSyntax {
                guard let declaration = Declaration(ExprSyntax(node)) else {
                    return super.visit(node)
                }
                let version = declaration.organization.map(self.plan.organizations.contains) == true ? self.plan.version : nil
                let traits = self.plan.conditions[declaration.identity]
                guard version != nil || traits != nil else { return ExprSyntax(node) }
                let arguments = node.arguments.map { argument in
                    switch argument.label?.text {
                    case "branch":
                        self.versioned(argument, at: version)

                    case "traits":
                        self.conditioned(argument, of: declaration.identity, on: traits)

                    default:
                        argument
                    }
                }
                return ExprSyntax(node.with(\.arguments, LabeledExprListSyntax(arguments)))
            }

            private func versioned(_ branch: LabeledExprSyntax, at version: Version.Semantic?) -> LabeledExprSyntax {
                guard let version,
                    branch.expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue == "main"
                else { return branch }
                self.versioned = self.versioned.add.saturating(.one)
                return LabeledExprSyntax(
                    leadingTrivia: branch.leadingTrivia,
                    expression: Self.parsed(".upToNextMinor(from: \(version.description.debugDescription))"),
                    trailingComma: branch.trailingComma
                )
            }

            private func conditioned(
                _ request: LabeledExprSyntax,
                of identity: Swift.String,
                on traits: [Swift.String: Swift.Set<Swift.String>]?
            ) -> LabeledExprSyntax {
                guard let traits, let array = request.expression.as(ArrayExprSyntax.self) else { return request }
                let elements = array.elements.map { element in
                    guard let name = Self.name(of: element.expression), let guards = traits[name]
                    else { return element }
                    self.conditioned.append("\(identity).\(name)")
                    let leading = element.expression.leadingTrivia
                    let trailing = element.expression.trailingTrivia
                    let request = ".trait(name: \(name.debugDescription), condition: .when(traits: \(guards.sorted())))"
                    return element.with(\.expression, Self.parsed("\(leading)\(request)\(trailing)"))
                }
                return request.with(\.expression, ExprSyntax(array.with(\.elements, ArrayElementListSyntax(elements))))
            }

            private static func parsed(_ source: Swift.String) -> ExprSyntax {
                var parser = Parser(source)
                return ExprSyntax.parse(from: &parser)
            }

            static func name(of expression: ExprSyntax) -> Swift.String? {
                if let literal = expression.as(StringLiteralExprSyntax.self) {
                    return literal.representedLiteralValue
                }
                guard let call = expression.as(FunctionCallExprSyntax.self),
                    call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text == "trait",
                    let name = call.arguments.first(where: { $0.label?.text == "name" })
                else { return nil }
                return name.expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
            }
        }

        fileprivate final class Census: SyntaxVisitor {
            let organizations: Swift.Set<Swift.String>
            var unreached: [Swift.String] = []

            init(organizations: Swift.Set<Swift.String>) {
                self.organizations = organizations
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if let declaration = Declaration(ExprSyntax(node)),
                    let organization = declaration.organization,
                    self.organizations.contains(organization),
                    node.arguments.contains(where: { ["branch", "revision"].contains($0.label?.text) })
                {
                    self.unreached.append(declaration.identity)
                }
                return .visitChildren
            }
        }
    }
#endif
