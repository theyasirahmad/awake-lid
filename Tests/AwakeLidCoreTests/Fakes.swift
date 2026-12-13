import Foundation
@testable import AwakeLidCore

/// Simulates pmset + sudo. `sleepDisabled` is the fake system state.
final class FakeSystem: CommandRunner {
    var sleepDisabled = false
    var passwordlessSudo = false
    var calls: [[String]] = []

    func run(_ executable: String, _ arguments: [String]) -> CommandResult {
        calls.append([executable] + arguments)
        switch (executable, arguments) {
        case (Pmset.path, ["-g"]):
            return CommandResult(status: 0, output: FakeSystem.pmsetOutput(sleepDisabled: sleepDisabled))
        case ("/usr/bin/sudo", let args) where args.first == "-n":
            guard passwordlessSudo else { return CommandResult(status: 1, output: "") }
            apply(Array(args.dropFirst()))
            return CommandResult(status: 0, output: "")
        case (Pmset.path, ["displaysleepnow"]):
            return CommandResult(status: 0, output: "")
        default:
            return CommandResult(status: 127, output: "")
        }
    }

    func apply(_ commandLine: [String]) {
        if commandLine == [Pmset.path] + Pmset.disableSleepArguments(true) { sleepDisabled = true }
        if commandLine == [Pmset.path] + Pmset.disableSleepArguments(false) { sleepDisabled = false }
    }

    static func pmsetOutput(sleepDisabled: Bool?) -> String {
        var lines = [
            "System-wide power settings:",
            "Currently in use:",
            " standby              1",
            " Sleep On Power Button 1",
            " hibernatefile        /var/vm/sleepimage",
            " powernap             1",
            " disksleep            10",
            " sleep                1 (sleep prevented by caffeinate)",
            " displaysleep         10",
        ]
        if let sleepDisabled {
            lines.insert(" SleepDisabled\t\t\(sleepDisabled ? 1 : 0)", at: 2)
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

final class FakeEscalator: PrivilegeEscalator {
    let system: FakeSystem
    var grant: Bool
    var prompts: [String] = []

    init(system: FakeSystem, grant: Bool) {
        self.system = system
        self.grant = grant
    }

    func runAsRoot(_ commandLine: String) -> Bool {
        prompts.append(commandLine)
        guard grant else { return false }
        system.apply(commandLine.split(separator: " ").map(String.init))
        return true
    }
}
