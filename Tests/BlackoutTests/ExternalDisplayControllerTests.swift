import Testing
import BlackoutCore

struct ExternalDisplayControllerTests {

    /// Counts calls and answers from a script of readings
    private final class Monitor {
        var answers: [Int?]
        var calls = 0
        init(_ answers: [Int?]) { self.answers = answers }
        func read() -> Int? {
            calls += 1
            return answers.isEmpty ? nil : answers.removeFirst()
        }
    }

    /// Some monitors drop a DDC read now and then (measured: about one in
    /// ten on an ASUS VG289). A single miss must not make a connected
    /// monitor count as unplugged, which would mute audio mid-work.
    @Test func aDroppedReadIsRetried() {
        let monitor = Monitor([nil, nil, 80])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == 80)
        #expect(monitor.calls == 3)
    }

    @Test func stopsAtTheFirstAnswer() {
        let monitor = Monitor([80, 20])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == 80)
        #expect(monitor.calls == 1)
    }

    /// A monitor that never answers is still reported as unreachable, after
    /// a bounded number of tries
    @Test func givesUpAfterTheAttempts() {
        let monitor = Monitor([nil, nil, nil, 80])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == nil)
        #expect(monitor.calls == 3)
    }

    /// A read that runs out of time is a monitor that is not answering at
    /// all (measured: about 6 s per m1ddc call). Asking again would only
    /// wait again, so the first timeout ends the attempts.
    @Test func aTimedOutReadStopsTheRetries() {
        var calls = 0
        let reading = ExternalDisplayController.firstReading(attempts: 3) { () -> ExternalDisplayController.Reading in
            calls += 1
            return calls == 1 ? .timedOut : .answered(80)
        }
        #expect(reading == nil)
        #expect(calls == 1)
    }

    /// A quick miss is still the dropped read above, and still retried
    @Test func aQuickMissIsStillRetried() {
        var answers: [ExternalDisplayController.Reading] = [.missed, .answered(80)]
        var calls = 0
        let reading = ExternalDisplayController.firstReading(attempts: 3) { () -> ExternalDisplayController.Reading in
            calls += 1
            return answers.removeFirst()
        }
        #expect(reading == 80)
        #expect(calls == 2)
    }
}
