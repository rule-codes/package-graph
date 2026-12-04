# package-graph-cli

Use this package when you want the `package-graph` command: the queries of package-graph, run from the command line on a folder of local SwiftPM packages. It is a package of its own, beside its root `..`, so that a consumer of the `Package Graph` libraries does not take the command's dependencies. Build it with `swift build --product package-graph` in this folder. Start from `Tool`, whose cases are the subcommands.

## Laws

- Every subcommand takes `--root`, the workspace folder, which is the current folder by default.
- `list`, `topo`, `cycles`, `scc`, `dot`, `dependents-of` and `dependencies-of` search two levels below the root. `trait-mismatches` and `rewrite` search three levels deep by default, and `--search-depth` changes that.
- `rewrite` is a dry run unless `--write` is given, requires `--organizations`, and versions to 0.0.100 by default. It exits with status 1 when a manifest could not be evaluated, read or written, or a branch dependency is left unreached. `trait-mismatches` exits with status 1 when a manifest could not be evaluated or a mismatch misses a dependency. A workspace error exits with 2, a cycle in `topo` with 3, and a usage error with 64.
- A negative `--depth` or `--search-depth` counts as zero.
