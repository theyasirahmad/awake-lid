#if os(macOS)
import AppKit
import AwakeLidCore

/// Shows the standard macOS administrator dialog and runs one command as root.
/// macOS shows the password field itself; AwakeLid never sees or stores the password.
struct AdminPrompt: PrivilegeEscalator {
    func runAsRoot(_ commandLine: String) -> Bool {
        AdminPrompt.run(commandLine)
    }

    static func run(_ shellCommand: String) -> Bool {
        let escaped = shellCommand
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = "do shell script \"\(escaped)\" "
            + "with prompt \"AwakeLid needs your permission to change sleep settings.\" "
            + "with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error { log.notice("Admin command not run: \(String(describing: error[NSAppleScript.errorNumber]), privacy: .public)") }
        return error == nil
    }
}

/// Installs or removes /etc/sudoers.d/awakelid (see SudoersRule for what it allows).
enum PasswordlessMode {
    enum Failure: Error {
        case unsupportedUsername
        case cancelledOrInvalid
    }

    static func install() -> Result<Void, Failure> {
        guard let content = SudoersRule.content(forUser: NSUserName()) else {
            return .failure(.unsupportedUsername)
        }
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("awakelid-\(UUID().uuidString).sudoers")
        guard (try? content.write(to: tmp, atomically: true, encoding: .utf8)) != nil,
              !tmp.path.contains("'") else {
            return .failure(.cancelledOrInvalid)
        }
        defer { try? FileManager.default.removeItem(at: tmp) }

        // visudo validates syntax first, so a bad file can never lock you out of sudo.
        let command = "/usr/sbin/visudo -cf '\(tmp.path)' && /bin/mkdir -p /etc/sudoers.d && "
            + "/usr/bin/install -m 0440 -o root -g wheel '\(tmp.path)' \(SudoersRule.path)"
        return AdminPrompt.run(command) ? .success(()) : .failure(.cancelledOrInvalid)
    }

    static func remove() -> Bool {
        AdminPrompt.run("/bin/rm -f \(SudoersRule.path)")
    }
}
#endif
