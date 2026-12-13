import XCTest
@testable import AwakeLidCore

final class SafetyPolicyTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let defaults = SafetySettings.defaults

    private func reason(_ settings: SafetySettings? = nil,
                        power: PowerSnapshot? = PowerSnapshot(onACPower: true, batteryPercent: 80),
                        thermal: ThermalLevel = .nominal,
                        endsAt: Date? = nil) -> StopReason? {
        SafetyPolicy.stopReason(settings: settings ?? defaults, power: power,
                                thermal: thermal, now: now, endsAt: endsAt)
    }

    func testNothingToDoInNormalConditions() {
        XCTAssertNil(reason())
    }

    func testTimerFinished() {
        XCTAssertEqual(reason(endsAt: now), .timerFinished)
        XCTAssertEqual(reason(endsAt: now.addingTimeInterval(-1)), .timerFinished)
        XCTAssertNil(reason(endsAt: now.addingTimeInterval(60)))
    }

    func testLowBatteryOnlyOnBattery() {
        XCTAssertEqual(reason(power: .init(onACPower: false, batteryPercent: 10)), .lowBattery(percent: 10))
        XCTAssertEqual(reason(power: .init(onACPower: false, batteryPercent: 3)), .lowBattery(percent: 3))
        XCTAssertNil(reason(power: .init(onACPower: false, batteryPercent: 11)))
        XCTAssertNil(reason(power: .init(onACPower: true, batteryPercent: 2)), "charging: never stop for battery")
    }

    func testBatteryFloorZeroDisablesCheck() {
        var s = defaults
        s.batteryFloorPercent = 0
        XCTAssertNil(reason(s, power: .init(onACPower: false, batteryPercent: 1)))
    }

    func testDesktopMacWithoutBattery() {
        var s = defaults
        s.stopWhenUnplugged = true
        XCTAssertNil(reason(s, power: .init(onACPower: true, batteryPercent: nil)))
        XCTAssertNil(reason(s, power: nil))
    }

    func testUnplugged() {
        var s = defaults
        s.stopWhenUnplugged = true
        XCTAssertEqual(reason(s, power: .init(onACPower: false, batteryPercent: 90)), .unplugged)
        XCTAssertNil(reason(defaults, power: .init(onACPower: false, batteryPercent: 90)))
    }

    func testHeat() {
        XCTAssertNil(reason(thermal: .fair))
        XCTAssertEqual(reason(thermal: .serious), .highTemperature)
        XCTAssertEqual(reason(thermal: .critical), .highTemperature)
        var s = defaults
        s.stopOnHighTemperature = false
        XCTAssertNil(reason(s, thermal: .critical))
    }

    func testPriorityTimerThenHeatThenPower() {
        let low = PowerSnapshot(onACPower: false, batteryPercent: 2)
        XCTAssertEqual(reason(power: low, thermal: .critical, endsAt: now), .timerFinished)
        XCTAssertEqual(reason(power: low, thermal: .critical), .highTemperature)
    }

    func testMessagesAreHumanReadable() {
        XCTAssertEqual(StopReason.lowBattery(percent: 9).message, "Turned off because the battery reached 9%.")
    }
}
