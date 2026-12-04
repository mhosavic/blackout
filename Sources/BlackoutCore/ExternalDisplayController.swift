import Foundation
import CoreGraphics

public struct ExternalDisplayController {

    /// Whether any non-builtin display is online right now. CoreGraphics
    /// presence, not DDC: it answers even when the display is asleep, which
    /// is why the lid watcher uses it instead of the m1ddc probe. Returns
    /// false on failure so callers fail toward locking.
    public static func isExternalDisplayOnline() -> Bool {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &count) == .success else { return false }
        return ids.prefix(Int(count)).contains { CGDisplayIsBuiltin($0) == 0 }
    }

    /// Full path to m1ddc, resolved once per run. Homebrew locations are
    /// checked explicitly because the menu bar app runs under launchd,
    /// whose PATH does not include them.
    private static let m1ddcPath: String? = {
        let candidates = ["/opt/homebrew/bin/m1ddc", "/usr/local/bin/m1ddc"]
        if let found = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) {
            return found
        }
        return Shell.output("/usr/bin/which", ["m1ddc"])
    }()

    /// Whether m1ddc, which dimming an external display depends on, is installed
    public static func isM1ddcInstalled() -> Bool {
        return m1ddcPath != nil
    }

    /// How long one m1ddc read may take. A monitor that answers does so in
    /// about 0.1 s; one that does not keeps m1ddc busy for about 6 s, and
    /// three of those held blackout up for nearly 20 s. m1ddc 1.3.3 already
    /// retries a read four times: an empty or garbled reply costs about
    /// 0.1 s more, and a stalled device call about 1.5 s, so 2 s still
    /// leaves room for one stalled call followed by an answer.
    static let readTimeout: TimeInterval = 2

    /// Get the current luminance of external display (0 - 100, or nil if unavailable)
    public static func getLuminance() -> Int? {
        guard let m1ddc = m1ddcPath else { return nil }

        // Some monitors drop a DDC read now and then, and a miss here makes
        // a connected monitor count as unplugged — so ask up to three times.
        // A read that runs out of time is not a dropped one: that monitor
        // is not answering at all, and asking again would only wait again.
        return firstReading(attempts: 3) {
            reading(from: Shell.outcome(m1ddc, ["get", "luminance"], timeout: readTimeout))
        }
    }

    /// What one m1ddc run of `get luminance` counts as
    public static func reading(from outcome: Shell.Outcome) -> Reading {
        switch outcome {
        case .timedOut:
            return .timedOut
        case .failed:
            return .missed
        case .output(let output):
            guard let luminance = Int(output) else { return .missed }
            // Some monitors return negative values; default to 15 in that case
            return .answered(luminance >= 0 ? luminance : 15)
        }
    }

    /// What one attempt at reading the monitor got
    public enum Reading: Equatable {
        case answered(Int)
        /// Failed quickly or gave no number: worth asking again
        case missed
        /// Ran out of time: the monitor is not answering, so stop asking
        case timedOut
    }

    /// The first answer from `read`, trying up to `attempts` times, or nil
    /// as soon as one attempt runs out of time
    public static func firstReading(attempts: Int, read: () -> Reading) -> Int? {
        for _ in 0..<attempts {
            switch read() {
            case .answered(let reading): return reading
            case .missed: continue
            case .timedOut: return nil
            }
        }
        return nil
    }

    /// Set the luminance of external display
    public static func setLuminance(_ level: Int) {
        guard let m1ddc = m1ddcPath else { return }
        Shell.run(m1ddc, ["set", "luminance", String(level)])
    }

    /// Dim external display to minimum
    public static func dim() {
        setLuminance(0)
    }
}
