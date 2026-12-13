import XCTest
@testable import AwakeLidCore

final class SudoersRuleTests: XCTestCase {
    func testRuleAllowsOnlyTwoExactCommands() throws {
        let content = try XCTUnwrap(SudoersRule.content(forUser: "appleseed"))
        let ruleLines = content.split(separator: "\n").filter { !$0.hasPrefix("#") }
        XCTAssertEqual(ruleLines, [
            "appleseed ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1",
        ])
        XCTAssertTrue(content.hasSuffix("\n"), "sudoers files must end with a newline")
    }

    func testAcceptsNormalMacUsernames() {
        for name in ["appleseed", "john.doe", "dev_01", "a-b", "Admin2"] {
            XCTAssertTrue(SudoersRule.isValidUsername(name), name)
        }
    }

    func testRejectsNamesThatCouldWidenTheRule() {
        for name in ["", "ALL", "all", "a b", "a,b", "bob\nALL ALL=(ALL) ALL", "x=y", "\"q\"",
                     "-root", ".hidden", "%admin", "user#1", String(repeating: "a", count: 65)] {
            XCTAssertFalse(SudoersRule.isValidUsername(name), name)
            XCTAssertNil(SudoersRule.content(forUser: name), name)
        }
    }
}
