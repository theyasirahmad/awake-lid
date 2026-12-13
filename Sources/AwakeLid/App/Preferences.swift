#if os(macOS)
import Foundation
import AwakeLidCore

/// User preferences in UserDefaults. Views bind to the same keys with @AppStorage,
/// so defaults here and in views must match.
final class Preferences {
    enum Key {
        static let durationChoice = "durationChoice"
        static let customMinutes = "customMinutes"
        static let showCountdown = "showCountdownInMenuBar"
        static let batteryFloor = "batteryFloorPercent"
        static let stopWhenUnplugged = "stopWhenUnplugged"
        static let stopOnHeat = "stopOnHighTemperature"
        static let lidDisplay = "sleepDisplayWhenLidClosed"
        static let sessionActive = "sessionActive"
        static let offeredPasswordless = "offeredPasswordless"
        static let completedWelcome = "completedWelcome"
    }

    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        store.register(defaults: [
            Key.durationChoice: DurationChoice.indefinitely.rawValue,
            Key.customMinutes: CustomDuration.defaultMinutes,
            Key.showCountdown: true,
            Key.batteryFloor: SafetySettings.defaults.batteryFloorPercent,
            Key.stopWhenUnplugged: SafetySettings.defaults.stopWhenUnplugged,
            Key.stopOnHeat: SafetySettings.defaults.stopOnHighTemperature,
            Key.lidDisplay: true,
            Key.sessionActive: false,
            Key.offeredPasswordless: false,
            Key.completedWelcome: false,
        ])
    }

    var durationChoice: DurationChoice {
        get { DurationChoice(storedValue: store.integer(forKey: Key.durationChoice)) }
        set { store.set(newValue.rawValue, forKey: Key.durationChoice) }
    }

    var customMinutes: Int {
        get { CustomDuration.clamp(store.integer(forKey: Key.customMinutes)) }
        set { store.set(CustomDuration.clamp(newValue), forKey: Key.customMinutes) }
    }

    /// Minutes for the next session, or nil for "until turned off".
    var selectedMinutes: Int? { durationChoice.minutes(custom: customMinutes) }

    var sleepDisplayWhenLidClosed: Bool { store.bool(forKey: Key.lidDisplay) }

    var safety: SafetySettings {
        SafetySettings(batteryFloorPercent: store.integer(forKey: Key.batteryFloor),
                       stopWhenUnplugged: store.bool(forKey: Key.stopWhenUnplugged),
                       stopOnHighTemperature: store.bool(forKey: Key.stopOnHeat))
    }

    /// True while AwakeLid has sleep disabled; lets the next launch clean up after a crash.
    var sessionActive: Bool {
        get { store.bool(forKey: Key.sessionActive) }
        set { store.set(newValue, forKey: Key.sessionActive) }
    }

    var offeredPasswordless: Bool {
        get { store.bool(forKey: Key.offeredPasswordless) }
        set { store.set(newValue, forKey: Key.offeredPasswordless) }
    }

    var completedWelcome: Bool {
        get { store.bool(forKey: Key.completedWelcome) }
        set { store.set(newValue, forKey: Key.completedWelcome) }
    }
}
#endif
