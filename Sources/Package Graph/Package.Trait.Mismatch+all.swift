extension Package.Trait.Mismatch {

    public static func all(in evaluations: [Package.Manifest.Evaluation]) -> [Self] {
        var byIdentity: [Swift.String: Package.Manifest.Evaluation] = [:]
        for evaluation in evaluations {
            byIdentity[evaluation.name.underlying.lowercased()] = evaluation
        }
        var mismatches: [Self] = []
        for evaluation in evaluations {
            let uses = Usage(evaluation)
            for dependency in evaluation.dependencies where !dependency.traits.isEmpty {
                let token = dependency.identity.underlying.lowercased()
                let use: Package.Trait.Use
                let traits: [Package.Dependency.Evaluation.Trait]
                switch uses.guards(of: token) {
                case .none:
                    use = .unused
                    traits = dependency.traits

                case .some(nil):
                    continue

                case .some(let guards?):
                    use = .guarded(by: guards)
                    traits = dependency.traits.filter { request in
                        guard let condition = request.condition?.traits else { return true }
                        return condition.contains { uses.closure(of: [$0]).isDisjoint(with: guards) }
                    }
                }
                guard !traits.isEmpty else { continue }
                mismatches.append(
                    Self(
                        package: evaluation.name,
                        dependency: dependency.identity,
                        traits: traits,
                        use: use,
                        consequences: byIdentity[token].map { requested in
                            Usage(requested).enabled(by: Swift.Set(traits.map(\.name)))
                        }
                    )
                )
            }
        }
        return mismatches
    }
}

extension Package.Trait.Mismatch {

    fileprivate struct Usage {

        let evaluation: Package.Manifest.Evaluation

        let conditions: [Swift.String: [Swift.Set<Swift.String>?]]

        init(_ evaluation: Package.Manifest.Evaluation) {
            self.evaluation = evaluation
            let targets = Swift.Dictionary(
                evaluation.targets.map { ($0.name.underlying, $0) },
                uniquingKeysWith: { first, _ in first }
            )
            var reached: Swift.Set<Swift.String> = []
            var pending = evaluation.products.flatMap { $0.targets.map(\.underlying) }
            while let name = pending.popLast() {
                guard let target = targets[name], reached.insert(name).inserted else { continue }
                for dependency in target.dependencies {
                    switch dependency {
                    case .target(let local):
                        pending.append(local.underlying)

                    case .byName(let local) where targets[local] != nil:
                        pending.append(local)

                    case .product, .byName:
                        continue
                    }
                }
            }
            var conditions: [Swift.String: [Swift.Set<Swift.String>?]] = [:]
            for name in reached {
                guard let target = targets[name] else { continue }
                for dependency in target.dependencies {
                    let token: Swift.String
                    switch dependency {
                    case .product(_, let package):
                        token = package.underlying.lowercased()

                    case .byName(let product) where targets[product] == nil:
                        token = product.lowercased()

                    case .target, .byName:
                        continue
                    }
                    conditions[token, default: []].append(target.conditions[dependency]?.traits)
                }
            }
            self.conditions = conditions
        }
    }
}

extension Package.Trait.Mismatch.Usage {

    func guards(of token: Swift.String) -> Swift.Set<Swift.String>?? {
        guard let uses = self.conditions[token] else { return nil }
        var guards: Swift.Set<Swift.String> = []
        for use in uses {
            guard let use else { return .some(nil) }
            guards.formUnion(use)
        }
        return .some(guards)
    }

    func closure(of traits: Swift.Set<Swift.String>) -> Swift.Set<Swift.String> {
        let enables = Swift.Dictionary(
            self.evaluation.traits.map { ($0.name, $0.enabledTraits) },
            uniquingKeysWith: { first, _ in first }
        )
        var closure: Swift.Set<Swift.String> = []
        var pending = Swift.Array(traits)
        while let trait = pending.popLast() {
            guard closure.insert(trait).inserted else { continue }
            pending.append(contentsOf: enables[trait] ?? [])
        }
        return closure
    }

    func enabled(
        by requested: Swift.Set<Swift.String>
    ) -> [Package.Dependency.Evaluation.Identity] {
        let enabled = self.closure(of: requested)
        let defaults = self.closure(of: ["default"])
        return self.evaluation.dependencies.filter { dependency in
            guard case .some(let guards?) = guards(of: dependency.identity.underlying.lowercased())
            else { return false }
            return !guards.isDisjoint(with: enabled) && guards.isDisjoint(with: defaults)
        }.map(\.identity)
    }
}
