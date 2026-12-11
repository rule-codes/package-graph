extension Package.Trait {

    public struct Mismatch: Swift.Sendable, Swift.Hashable {

        public let package: Package.Name

        public let dependency: Package.Dependency.Evaluation.Identity

        public let traits: [Package.Dependency.Evaluation.Trait]

        public let use: Package.Trait.Use

        public let consequences: [Package.Dependency.Evaluation.Identity]?

        public init(
            package: Package.Name,
            dependency: Package.Dependency.Evaluation.Identity,
            traits: [Package.Dependency.Evaluation.Trait],
            use: Package.Trait.Use,
            consequences: [Package.Dependency.Evaluation.Identity]?
        ) {
            self.package = package
            self.dependency = dependency
            self.traits = traits
            self.use = use
            self.consequences = consequences
        }
    }
}
