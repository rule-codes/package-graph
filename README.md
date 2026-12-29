# package-graph

Use this package when you have a folder of local SwiftPM packages and need to know how they depend on each other: what a change to one package affects, in what order to build them, or where the cycles are.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/package-graph", branch: "main")`
- `.product(name: "Package Graph", package: "package-graph")`
- `.product(name: "Package Graph Syntax", package: "package-graph")`

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Package Graph` (library)
- `Package Graph Syntax` (library)

## Traits

- `SwiftSyntax`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Package_Graph

- `Package.Graph` (struct)
- `Package.Graph.Cycle` (struct)
- `Package.Graph.Edges` (struct)
- `Package.Graph.Error` (enum)
- `Package.Graph.Wave` (struct)
- `Package.Trait` (enum)
- `Package.Trait.Mismatch` (struct)
- `Package.Trait.Rewrite` (struct)
- `Package.Trait.Use` (enum)
- `Package.Workspace` (struct)
- `Package.Workspace.Configuration` (struct)
- `Package.Workspace.Error` (enum)

### Package_Graph_Syntax

- `Package.Trait.Gate` (enum)
- `Package.Trait.Revision` (struct)
