import Testing
import Foundation
@testable import BlackoutCore

struct ShellTests {

    /// A command past its time limit is killed and reported as timed out,
    /// not as a failure: the m1ddc read stops retrying on the one but not
    /// the other
    @Test func aCommandPastItsLimitIsKilledAndReportedAsTimedOut() {
        let started = Date()
        #expect(Shell.outcome("/bin/sleep", ["5"], timeout: 0.2) == .timedOut)
        #expect(Date().timeIntervalSince(started) < 2)
    }

    @Test func aQuickFailureIsNotATimeout() {
        #expect(Shell.outcome("/usr/bin/false", [], timeout: 2) == .failed)
    }

    @Test func outputIsTrimmed() {
        #expect(Shell.outcome("/bin/echo", ["80"], timeout: 2) == .output("80"))
        #expect(Shell.output("/bin/echo", ["80"]) == "80")
    }
}
