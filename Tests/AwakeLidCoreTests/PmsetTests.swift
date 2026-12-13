import XCTest
@testable import AwakeLidCore

final class PmsetTests: XCTestCase {
    func testDetectsSleepDisabled() {
        XCTAssertTrue(Pmset.isSleepDisabled(settingsOutput: FakeSystem.pmsetOutput(sleepDisabled: true)))
    }

    func testDetectsSleepEnabled() {
        XCTAssertFalse(Pmset.isSleepDisabled(settingsOutput: FakeSystem.pmsetOutput(sleepDisabled: false)))
    }

    func testMissingKeyMeansSleepAllowed() {
        XCTAssertFalse(Pmset.isSleepDisabled(settingsOutput: FakeSystem.pmsetOutput(sleepDisabled: nil)))
    }

    func testEmptyOutputMeansSleepAllowed() {
        XCTAssertFalse(Pmset.isSleepDisabled(settingsOutput: ""))
    }

    func testSpacesInsteadOfTabs() {
        XCTAssertTrue(Pmset.isSleepDisabled(settingsOutput: "  SleepDisabled     1\n"))
    }

    func testDoesNotMatchSimilarKeys() {
        XCTAssertFalse(Pmset.isSleepDisabled(settingsOutput: " SleepDisabledFoo 1\n sleep 1\n"))
    }

    func testCommandLines() {
        XCTAssertEqual(Pmset.disableSleepCommandLine(true), "/usr/bin/pmset -a disablesleep 1")
        XCTAssertEqual(Pmset.disableSleepCommandLine(false), "/usr/bin/pmset -a disablesleep 0")
    }
}
