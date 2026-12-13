import XCTest
@testable import AwakeLidCore

final class SessionTests: XCTestCase {
    func testDurationChoices() {
        XCTAssertNil(DurationChoice.indefinitely.minutes(custom: 30))
        XCTAssertEqual(DurationChoice.twoHours.minutes(custom: 30), 120)
        XCTAssertEqual(DurationChoice.custom.minutes(custom: 45), 45)
        XCTAssertEqual(DurationChoice(storedValue: 240), .fourHours)
        XCTAssertEqual(DurationChoice(storedValue: -1), .custom)
        XCTAssertEqual(DurationChoice(storedValue: 7), .indefinitely, "unknown values fall back safely")
        XCTAssertEqual(DurationChoice.allCases.map(\.shortTitle), ["∞", "1h", "2h", "4h", "8h", "Custom"])
    }

    func testCustomDurationIsClamped() {
        XCTAssertEqual(DurationChoice.custom.minutes(custom: 0), 1)
        XCTAssertEqual(DurationChoice.custom.minutes(custom: -20), 1)
        XCTAssertEqual(DurationChoice.custom.minutes(custom: 5000), 1440)
        XCTAssertEqual(CustomDuration.clamp(90), 90)
    }

    func testRemainingFormat() {
        XCTAssertEqual(TimeFormat.remaining(0), "<1m")
        XCTAssertEqual(TimeFormat.remaining(59), "<1m")
        XCTAssertEqual(TimeFormat.remaining(60), "1m")
        XCTAssertEqual(TimeFormat.remaining(45 * 60), "45m")
        XCTAssertEqual(TimeFormat.remaining(2 * 3600 + 5 * 60), "2h 05m")
        XCTAssertEqual(TimeFormat.remaining(-30), "<1m")
    }

    func testCountdownFormat() {
        XCTAssertEqual(TimeFormat.countdown(0), "0:00")
        XCTAssertEqual(TimeFormat.countdown(9.2), "0:10")
        XCTAssertEqual(TimeFormat.countdown(42 * 60 + 7), "42:07")
        XCTAssertEqual(TimeFormat.countdown(3600 + 42 * 60 + 7), "1:42:07")
        XCTAssertEqual(TimeFormat.countdown(-5), "0:00")
    }

    func testDurationLabel() {
        XCTAssertEqual(TimeFormat.duration(minutes: 45), "45 min")
        XCTAssertEqual(TimeFormat.duration(minutes: 60), "1 hr")
        XCTAssertEqual(TimeFormat.duration(minutes: 90), "1 hr 30 min")
        XCTAssertEqual(TimeFormat.duration(minutes: 480), "8 hr")
    }

    func testProgress() {
        let start = Date(timeIntervalSince1970: 0)
        let end = start.addingTimeInterval(100)
        XCTAssertEqual(SessionProgress.fraction(start: start, end: end, now: start), 0)
        XCTAssertEqual(SessionProgress.fraction(start: start, end: end, now: start.addingTimeInterval(25)), 0.25)
        XCTAssertEqual(SessionProgress.fraction(start: start, end: end, now: end.addingTimeInterval(9)), 1)
        XCTAssertEqual(SessionProgress.fraction(start: start, end: start, now: start), 1)
    }

    func testURLCommands() {
        func p(_ s: String) -> URLCommand? { URLCommand.parse(URL(string: s)!) }
        XCTAssertEqual(p("awakelid://on"), .on(minutes: nil))
        XCTAssertEqual(p("awakelid://on?minutes=90"), .on(minutes: 90))
        XCTAssertEqual(p("AWAKELID://ON"), .on(minutes: nil))
        XCTAssertEqual(p("awakelid://start"), .on(minutes: nil))
        XCTAssertEqual(p("awakelid://off"), .off)
        XCTAssertEqual(p("awakelid://stop"), .off)
        XCTAssertEqual(p("awakelid://toggle"), .toggle)
        XCTAssertEqual(p("awakelid:off"), .off)
        XCTAssertNil(p("awakelid://on?minutes=0"))
        XCTAssertNil(p("awakelid://on?minutes=99999"))
        XCTAssertNil(p("awakelid://on?minutes=abc"))
        XCTAssertNil(p("awakelid://explode"))
        XCTAssertNil(p("https://on"))
    }
}
