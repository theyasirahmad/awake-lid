import XCTest
@testable import AwakeLidCore

final class SleepControllerTests: XCTestCase {
    func testPasswordlessPathNeverPrompts() {
        let sys = FakeSystem()
        sys.passwordlessSudo = true
        let esc = FakeEscalator(system: sys, grant: true)
        let c = SleepController(runner: sys, escalator: esc, fileExists: { _ in true })

        XCTAssertTrue(c.setSleepDisabled(true, allowPrompt: true))
        XCTAssertTrue(sys.sleepDisabled)
        XCTAssertTrue(esc.prompts.isEmpty)

        XCTAssertTrue(c.setSleepDisabled(false, allowPrompt: true))
        XCTAssertFalse(sys.sleepDisabled)
        XCTAssertTrue(esc.prompts.isEmpty)
    }

    func testFallsBackToAdminPrompt() {
        let sys = FakeSystem()
        let esc = FakeEscalator(system: sys, grant: true)
        let c = SleepController(runner: sys, escalator: esc, fileExists: { _ in false })

        XCTAssertTrue(c.setSleepDisabled(true, allowPrompt: true))
        XCTAssertEqual(esc.prompts, ["/usr/bin/pmset -a disablesleep 1"])
        XCTAssertTrue(c.isSleepDisabled)
    }

    func testUserCancelsPrompt() {
        let sys = FakeSystem()
        let esc = FakeEscalator(system: sys, grant: false)
        let c = SleepController(runner: sys, escalator: esc, fileExists: { _ in false })

        XCTAssertFalse(c.setSleepDisabled(true, allowPrompt: true))
        XCTAssertFalse(sys.sleepDisabled)
    }

    func testNoPromptWhenNotAllowed() {
        let sys = FakeSystem()
        sys.sleepDisabled = true
        let esc = FakeEscalator(system: sys, grant: true)
        let c = SleepController(runner: sys, escalator: esc, fileExists: { _ in false })

        XCTAssertFalse(c.setSleepDisabled(false, allowPrompt: false))
        XCTAssertTrue(esc.prompts.isEmpty, "background stops must never pop a password dialog")
        XCTAssertTrue(sys.sleepDisabled)
    }

    func testAlreadyInStateIsANoOp() {
        let sys = FakeSystem()
        let esc = FakeEscalator(system: sys, grant: true)
        let c = SleepController(runner: sys, escalator: esc, fileExists: { _ in false })

        XCTAssertTrue(c.setSleepDisabled(false, allowPrompt: true))
        XCTAssertTrue(esc.prompts.isEmpty)
        XCTAssertFalse(sys.calls.contains { $0.first == "/usr/bin/sudo" })
    }

    func testPasswordlessRuleDetection() {
        let sys = FakeSystem()
        let esc = FakeEscalator(system: sys, grant: true)
        var checked: String?
        let c = SleepController(runner: sys, escalator: esc, fileExists: { checked = $0; return true })
        XCTAssertTrue(c.hasPasswordlessRule)
        XCTAssertEqual(checked, "/etc/sudoers.d/awakelid")
    }

    func testDisplaySleepNeedsNoRoot() {
        let sys = FakeSystem()
        let c = SleepController(runner: sys, escalator: FakeEscalator(system: sys, grant: false))
        c.sleepDisplayNow()
        XCTAssertEqual(sys.calls.last, ["/usr/bin/pmset", "displaysleepnow"])
    }

    func testWatchdogScript() {
        let s = Watchdog.script(appPID: 4242)
        XCTAssertTrue(s.contains("kill -0 4242"))
        XCTAssertTrue(s.contains("/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0"))
        XCTAssertFalse(s.contains("disablesleep 1"), "watchdog must only ever restore sleep")
    }
}
