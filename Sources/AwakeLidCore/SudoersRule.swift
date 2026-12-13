import Foundation

/// The optional "don't ask for my password" rule.
///
/// It lets exactly one user run exactly two commands as root without a password:
///   /usr/bin/pmset -a disablesleep 0
///   /usr/bin/pmset -a disablesleep 1
/// sudo matches arguments exactly, so no other pmset option is unlocked.
public enum SudoersRule {
    public static let path = "/etc/sudoers.d/awakelid"

    public static let allowedCommands = [
        Pmset.disableSleepCommandLine(false),
        Pmset.disableSleepCommandLine(true),
    ]

    /// macOS short user names: letters, digits, underscore, dot, hyphen.
    /// Anything else (spaces, quotes, commas, newlines, `ALL`) is rejected so a
    /// crafted name can never widen the rule.
    public static func isValidUsername(_ name: String) -> Bool {
        guard (1...64).contains(name.count), name.uppercased() != "ALL" else { return false }
        guard let first = name.unicodeScalars.first, first != "-", first != "." else { return false }
        let allowed = CharacterSet(charactersIn:
            "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-")
        return name.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    /// File contents for /etc/sudoers.d/awakelid, or nil if the name is unsafe.
    public static func content(forUser user: String) -> String? {
        guard isValidUsername(user) else { return nil }
        return """
        # Installed by AwakeLid. Lets \(user) switch lid-closed sleep on/off without a password.
        # Only these two exact commands are allowed. Remove with: sudo rm \(path)
        \(user) ALL=(root) NOPASSWD: \(allowedCommands.joined(separator: ", "))

        """
    }
}
