import Testing
import BlackoutCore

struct ExternalDisplayControllerTests {

    /// Counts calls and answers from a script of readings
    private final class Monitor {
        var answers: [ExternalDisplayController.Reading]
        var calls = 0
        init(_ answers: [ExternalDisplayController.Reading]) { self.answers = answers }
        func read() -> ExternalDisplayController.Reading {
            calls += 1
            return answers.isEmpty ? .missed : answers.removeFirst()
        }
    }

    /// Some monitors drop a DDC read now and then (measured: about one in
    /// ten on an ASUS VG289). A single miss must not make a connected
    /// monitor count as unplugged, which would mute audio mid-work.
    @Test func aDroppedReadIsRetried() {
        let monitor = Monitor([.missed, .missed, .answered(80)])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == 80)
        #expect(monitor.calls == 3)
    }

    @Test func stopsAtTheFirstAnswer() {
        let monitor = Monitor([.answered(80), .answered(20)])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == 80)
        #expect(monitor.calls == 1)
    }

    /// A monitor that never answers is still reported as unreachable, after
    /// a bounded number of tries
    @Test func givesUpAfterTheAttempts() {
        let monitor = Monitor([.missed, .missed, .missed, .answered(80)])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == nil)
        #expect(monitor.calls == 3)
    }

    /// A read that runs out of time is a monitor that is not answering at
    /// all (measured: about 6 s per m1ddc call). Asking again would only
    /// wait again, so the first timeout ends the attempts.
    @Test func aTimedOutReadStopsTheRetries() {
        let monitor = Monitor([.timedOut, .answered(80)])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == nil)
        #expect(monitor.calls == 1)
    }

    /// A quick miss is still the dropped read above, and still retried
    @Test func aQuickMissIsStillRetried() {
        let monitor = Monitor([.missed, .answered(80)])
        #expect(ExternalDisplayController.firstReading(attempts: 3, read: monitor.read) == 80)
        #expect(monitor.calls == 2)
    }

    /// How each way an m1ddc run can end counts as a reading: only running
    /// out of time stops the retries
    @Test func m1ddcOutcomesMapToReadings() {
        #expect(ExternalDisplayController.reading(from: .output("80")) == .answered(80))
        #expect(ExternalDisplayController.reading(from: .output("-1")) == .answered(15))
        #expect(ExternalDisplayController.reading(from: .output("DDC communication failure: no valid reply")) == .missed)
        #expect(ExternalDisplayController.reading(from: .failed) == .missed)
        #expect(ExternalDisplayController.reading(from: .timedOut) == .timedOut)
    }
}
