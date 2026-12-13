import Foundation

/// Runs a single command line as root, typically through the macOS admin password dialog.
public protocol PrivilegeEscalator {
    func runAsRoot(_ commandLine: String) -> Bool
}

/// Reads and changes the system-wide "disablesleep" flag.
///
/// Order of attempts when changing it:
///  1. `sudo -n` (works silently only if the optional sudoers rule is installed)
///  2. the admin password dialog, if `allowPrompt` is true
/// Every change is verified by reading `pmset -g` back.
public final class SleepController {
    private let runner: CommandRunner
    private let escalator: PrivilegeEscalator
    private let fileExists: (String) -> Bool

    public init(runner: CommandRunner = ProcessRunner(),
                escalator: PrivilegeEscalator,
                fileExists: @escaping (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }) {
        self.runner = runner
        self.escalator = escalator
        self.fileExists = fileExists
    }

    public var isSleepDisabled: Bool {
        Pmset.isSleepDisabled(settingsOutput: runner.run(Pmset.path, Pmset.readArguments).output)
    }

    /// True when the passwordless sudoers rule is installed.
    public var hasPasswordlessRule: Bool { fileExists(SudoersRule.path) }

    /// Returns true if the system ends up in the requested state.
    @discardableResult
    public func setSleepDisabled(_ disabled: Bool, allowPrompt: Bool) -> Bool {
        if isSleepDisabled == disabled { return true }

        let sudo = runner.run("/usr/bin/sudo", ["-n", Pmset.path] + Pmset.disableSleepArguments(disabled))
        if sudo.succeeded, isSleepDisabled == disabled { return true }

        guard allowPrompt else { return false }
        guard escalator.runAsRoot(Pmset.disableSleepCommandLine(disabled)) else { return false }
        return isSleepDisabled == disabled
    }

    /// Turns the display off now (no root needed). Used when the lid closes so the
    /// internal panel is not left lit under the lid.
    public func sleepDisplayNow() {
        _ = runner.run(Pmset.path, Pmset.displaySleepNowArguments)
    }
}

/// Shell snippet for the crash watchdog: waits for the app's PID to disappear,
/// then restores normal sleep if it is still disabled. It can only do that
/// silently, so it relies on the passwordless rule (sudo -n never prompts).
public enum Watchdog {
    public static func script(appPID: Int32) -> String {
        let restore = "/usr/bin/sudo -n " + Pmset.disableSleepCommandLine(false)
        return "while /bin/kill -0 \(appPID) 2>/dev/null; do /bin/sleep 2; done; "
            + "if \(Pmset.path) -g | /usr/bin/grep -Eq '^[[:space:]]*SleepDisabled[[:space:]]+1'; then \(restore); fi"
    }
}
