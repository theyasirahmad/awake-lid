import Foundation

/// Mirrors ProcessInfo.ThermalState without importing it, so tests can build anywhere.
public enum ThermalLevel: Int, Comparable, Sendable {
    case nominal = 0, fair, serious, critical

    public static func < (lhs: ThermalLevel, rhs: ThermalLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct PowerSnapshot: Equatable, Sendable {
    /// True when on the charger (or a desktop Mac).
    public var onACPower: Bool
    /// nil on Macs without a battery.
    public var batteryPercent: Int?

    public init(onACPower: Bool, batteryPercent: Int?) {
        self.onACPower = onACPower
        self.batteryPercent = batteryPercent
    }
}

public struct SafetySettings: Equatable, Sendable {
    /// Turn off on battery at or below this percent. 0 disables the check.
    public var batteryFloorPercent: Int
    public var stopWhenUnplugged: Bool
    public var stopOnHighTemperature: Bool

    public init(batteryFloorPercent: Int, stopWhenUnplugged: Bool, stopOnHighTemperature: Bool) {
        self.batteryFloorPercent = batteryFloorPercent
        self.stopWhenUnplugged = stopWhenUnplugged
        self.stopOnHighTemperature = stopOnHighTemperature
    }

    public static let defaults = SafetySettings(
        batteryFloorPercent: 10, stopWhenUnplugged: false, stopOnHighTemperature: true)

    public static let batteryFloorChoices = [0, 5, 10, 20, 30]
}

public enum StopReason: Equatable, Sendable {
    case timerFinished
    case highTemperature
    case unplugged
    case lowBattery(percent: Int)

    public var message: String {
        switch self {
        case .timerFinished: return "Timer finished. Normal sleep is back."
        case .highTemperature: return "Turned off because the Mac got too hot."
        case .unplugged: return "Turned off because the charger was unplugged."
        case .lowBattery(let p): return "Turned off because the battery reached \(p)%."
        }
    }
}

/// Decides whether an active session must stop. Pure function: easy to test.
public enum SafetyPolicy {
    public static func stopReason(settings: SafetySettings,
                                  power: PowerSnapshot?,
                                  thermal: ThermalLevel,
                                  now: Date,
                                  endsAt: Date?) -> StopReason? {
        if let endsAt, now >= endsAt { return .timerFinished }
        if settings.stopOnHighTemperature, thermal >= .serious { return .highTemperature }
        guard let power else { return nil }
        if settings.stopWhenUnplugged, !power.onACPower, power.batteryPercent != nil { return .unplugged }
        if settings.batteryFloorPercent > 0, !power.onACPower,
           let pct = power.batteryPercent, pct <= settings.batteryFloorPercent {
            return .lowBattery(percent: pct)
        }
        return nil
    }
}
