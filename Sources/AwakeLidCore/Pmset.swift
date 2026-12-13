import Foundation

/// Everything AwakeLid knows about `pmset`, Apple's power-management tool.
public enum Pmset {
    public static let path = "/usr/bin/pmset"

    /// Arguments that read the current settings.
    public static let readArguments = ["-g"]

    /// Arguments that turn the display off immediately. Needs no root.
    public static let displaySleepNowArguments = ["displaysleepnow"]

    /// `pmset -a disablesleep 1|0`. With 1, macOS will not sleep at all,
    /// including when the lid is closed. With 0, normal sleep returns.
    public static func disableSleepArguments(_ disabled: Bool) -> [String] {
        ["-a", "disablesleep", disabled ? "1" : "0"]
    }

    /// The exact command line, as it appears in the sudoers rule and the admin prompt.
    public static func disableSleepCommandLine(_ disabled: Bool) -> String {
        ([path] + disableSleepArguments(disabled)).joined(separator: " ")
    }

    /// Parses `pmset -g` output. `SleepDisabled` only appears in some states;
    /// a missing key means sleep is allowed.
    public static func isSleepDisabled(settingsOutput: String) -> Bool {
        for line in settingsOutput.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            if fields.count >= 2, fields[0] == "SleepDisabled" {
                return fields[1] == "1"
            }
        }
        return false
    }
}
