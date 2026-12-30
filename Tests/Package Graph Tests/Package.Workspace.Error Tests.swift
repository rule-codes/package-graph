import Package_Manager
import Process
import Testing

@testable import Package_Graph

@Suite
struct `Package.Workspace.Error Tests` {

    @Test(arguments: [
        (Package.Manager.Error.execution(.executableNotFound("swift")), Package.Workspace.Error.subprocess("'/w/p' executableNotFound(\"swift\")")),
        (.output, .manifest("/w/p")),
        (.manifest, .decoding("/w/p")),
        (.state, .manifest("'/w/p' unexpected resolved-state error")),
        (.locked(directory: "/other"), .manifest("'/w/p' unexpected workspace-lock error")),
        (.timedOut(directory: "/other"), .manifest("'/w/p' unexpected deadline error")),
        (.manifestUnavailable(directory: "/other"), .manifest("'/other' manifest unavailable")),
        (.manifestChanged(directory: "/other"), .manifest("'/other' manifest changed during evaluation")),
        (.toolchain, .subprocess("'/w/p' toolchain unavailable")),
    ])
    func `a failure of the package manager names its directory and its kind`(
        failure: Package.Manager.Error,
        expected: Package.Workspace.Error
    ) {
        #expect(Package.Workspace.Error(failure, at: "/w/p") == expected)
    }

    @Test(arguments: [
        Package.Workspace.Error.missing("a"), .empty("a"), .manifest("a"), .decoding("a"), .subprocess("a"),
    ])
    func `every kind of failure gives its detail`(error: Package.Workspace.Error) {
        #expect(error.detail == "a")
    }
}
