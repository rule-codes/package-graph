import Product_Macro

extension Package.Trait {

    @Memberwise
    public struct Mismatch: Swift.Sendable, Swift.Hashable {

        public let package: Package.Name

        public let dependency: Package.Dependency.Evaluation.Identity

        public let traits: [Package.Dependency.Evaluation.Trait]

        public let use: Package.Trait.Use

        public let consequences: [Package.Dependency.Evaluation.Identity]?
    }
}
