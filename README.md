# package-graph

Use this package when you have a folder of local SwiftPM packages and need to know how they depend on each other: what a change to one package affects, in what order to build them, or where the cycles are.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/package-graph", branch: "main")`
- `.product(name: "Package Graph", package: "package-graph")`
- `.product(name: "Package Graph Syntax", package: "package-graph")`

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
