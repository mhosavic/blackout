import Testing
import Foundation
import BlackoutCore

struct ShellTests {

    /// A command past its time limit is killed and reported as timed out,
    /// not as a failure: the m1ddc read stops retrying on the one but not
    /// the other
    @Test func aCommandPastItsLimitIsKilledAndReportedAsTimedOut() {
        let started = Date()
        #expect(Shell.outcome("/bin/sleep", ["5"], timeout: 0.2) == .timedOut)
        #expect(Date().timeIntervalSince(started) < 2)
    }

    /// A child that ignores SIGTERM is killed a second later, so the limit
    /// is exceeded by at most that second
    @Test func aCommandIgnoringSIGTERMIsKilledASecondLater() {
        let started = Date()
        #expect(Shell.outcome("/bin/sh", ["-c", "trap '' TERM; exec /bin/sleep 5"], timeout: 0.2) == .timedOut)
        #expect(Date().timeIntervalSince(started) < 3)
    }

    /// A command that exits zero answered, even when the limit was reached
    /// as it finished: its output is not thrown away as a timeout
    @Test func aCommandThatExitsZeroAtTheLimitStillAnswers() {
        let script = "trap 'kill $!; echo 80; exit 0' TERM; /bin/sleep 5 & wait"
        #expect(Shell.outcome("/bin/sh", ["-c", script], timeout: 0.5) == .output("80"))
    }

    @Test func aQuickFailureIsNotATimeout() {
        #expect(Shell.outcome("/usr/bin/false", [], timeout: 2) == .failed)
    }

    @Test func outputIsTrimmed() {
        #expect(Shell.outcome("/bin/echo", ["80"], timeout: 2) == .output("80"))
        #expect(Shell.output("/bin/echo", ["80"]) == "80")
    }
}
