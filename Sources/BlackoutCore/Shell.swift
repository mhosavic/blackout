import Foundation

/// Minimal helper for spawning external commands
public enum Shell {

    /// How long a command may run before it is killed. Everything blackout
    /// runs answers in well under a second; one that does not has hung, and
    /// would otherwise hold a toggle — and the session lock — indefinitely.
    public static let timeout: TimeInterval = 10

    /// Stop `process` if it is still running after `limit`: SIGTERM, then
    /// SIGKILL a second later for a child that ignores it (one stuck in a
    /// device call does). Cancel the returned item once the process has
    /// exited; `stopped`, if given, records that the limit was hit.
    private static func stopAfterTimeout(_ process: Process, limit: TimeInterval = timeout, stopped: Stopped? = nil) -> DispatchWorkItem {
        let stop = DispatchWorkItem {
            guard process.isRunning else { return }
            stopped?.record()
            process.terminate()
            DispatchQueue.global().asyncAfter(deadline: .now() + 1) {
                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + limit, execute: stop)
        return stop
    }

    /// Whether a time limit stopped a command. Written on the timer's queue
    /// and read once the command has exited, hence the lock.
    private final class Stopped {
        private let lock = NSLock()
        private var stopped = false
        func record() { lock.withLock { stopped = true } }
        var happened: Bool { lock.withLock { stopped } }
    }

    /// How a command run by `outcome` ended
    public enum Outcome: Equatable {
        /// Exited zero, with its trimmed stdout
        case output(String)
        /// Failed to launch, exited nonzero, or printed something unreadable
        case failed
        /// Still running at its time limit, and killed
        case timedOut
    }

    /// Start a command and do not wait for it. stdio goes to /dev/null: the
    /// child may outlive us, and inheriting our stdout would hold open the
    /// pipe the menu bar app reads to EOF.
    static func spawn(_ path: String, _ arguments: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }

    /// Run a command quietly, discarding its output.
    /// Returns the exit status, or nil if it failed to launch.
    @discardableResult
    static func run(_ path: String, _ arguments: [String]) -> Int32? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            let stop = stopAfterTimeout(process)
            process.waitUntilExit()
            stop.cancel()
            return process.terminationStatus
        } catch {
            return nil
        }
    }

    /// Run a command and capture its trimmed stdout.
    /// Returns nil if it failed to launch, exited nonzero or timed out.
    public static func output(_ path: String, _ arguments: [String]) -> String? {
        guard case .output(let output) = outcome(path, arguments) else { return nil }
        return output
    }

    /// Run a command and capture its trimmed stdout, killing it after
    /// `timeout`. Unlike `output`, tells a command that hung apart from one
    /// that failed quickly: a caller that retries failures should not keep
    /// waiting on one that hangs. The limit is not a hard bound: a child
    /// that ignores SIGTERM runs a second longer, and one inside a device
    /// call dies only once that call returns.
    public static func outcome(_ path: String, _ arguments: [String], timeout limit: TimeInterval = timeout) -> Outcome {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            let stopped = Stopped()
            let stop = stopAfterTimeout(process, limit: limit, stopped: stopped)
            // Drain the pipe before waiting so large output can't deadlock
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            stop.cancel()
            // Exiting zero is an answer even if the limit was reached as the
            // command finished; anything else past the limit was stopped by it
            if stopped.happened && process.terminationStatus != 0 { return .timedOut }
            guard process.terminationStatus == 0,
                  let output = String(data: data, encoding: .utf8) else { return .failed }
            return .output(output.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch {
            return .failed
        }
    }

    /// Run a command attached to the terminal, so tools like sudo can prompt
    /// for a password. Uses posix_spawn directly rather than Process, because
    /// Process moves children into their own (background) process group,
    /// where reading the terminal stops them with SIGTTIN and the password
    /// prompt hangs forever. Spawning without POSIX_SPAWN_SETPGROUP keeps
    /// the child in our foreground group.
    /// Returns the exit status, or nil if it failed to launch.
    static func runInteractive(_ path: String, _ arguments: [String]) -> Int32? {
        var argv: [UnsafeMutablePointer<CChar>?] = ([path] + arguments).map { strdup($0) }
        argv.append(nil)
        defer { argv.forEach { free($0) } }

        var pid: pid_t = 0
        guard posix_spawn(&pid, path, nil, nil, argv, environ) == 0 else { return nil }
        return waitForExit(pid)
    }

    /// Start a command in a session of its own and return its PID without
    /// waiting: it survives whatever stops its parent's process group.
    /// stdin is /dev/null; stdout and stderr are appended to `output`; no
    /// other descriptor is inherited. SIGTERM and SIGINT start at their
    /// defaults, since the menu bar app ignores both to handle them itself.
    static func spawnDetached(_ path: String, _ arguments: [String], output: URL) -> pid_t? {
        var argv: [UnsafeMutablePointer<CChar>?] = ([path] + arguments).map { strdup($0) }
        argv.append(nil)
        defer { argv.forEach { free($0) } }

        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        let flags = POSIX_SPAWN_SETSID | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_CLOEXEC_DEFAULT
        posix_spawnattr_setflags(&attributes, Int16(flags))
        var defaults = sigset_t()
        sigemptyset(&defaults)
        sigaddset(&defaults, SIGTERM)
        sigaddset(&defaults, SIGINT)
        posix_spawnattr_setsigdefault(&attributes, &defaults)
        var unblocked = sigset_t()
        sigemptyset(&unblocked)
        posix_spawnattr_setsigmask(&attributes, &unblocked)

        var files: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&files)
        defer { posix_spawn_file_actions_destroy(&files) }
        posix_spawn_file_actions_addopen(&files, 0, "/dev/null", O_RDONLY, 0)
        posix_spawn_file_actions_addopen(&files, 1, output.path, O_WRONLY | O_CREAT | O_APPEND, 0o644)
        posix_spawn_file_actions_adddup2(&files, 1, 2)

        var pid: pid_t = 0
        guard posix_spawn(&pid, path, &files, &attributes, argv, environ) == 0 else { return nil }
        return pid
    }

    /// Wait for a child to end and return its exit code, mapping a signal
    /// death to the shell convention of 128 + signal (-1 if it cannot be
    /// waited for)
    static func waitForExit(_ pid: pid_t) -> Int32 {
        var status: Int32 = 0
        while waitpid(pid, &status, 0) == -1 {
            if errno != EINTR { return -1 }
        }
        if (status & 0x7f) == 0 {
            return (status >> 8) & 0xff
        }
        return 128 + (status & 0x7f)
    }
}
