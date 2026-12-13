#if os(macOS)
import AppKit
import IOKit
import IOKit.ps
import AwakeLidCore

/// Read-only probes of the hardware state. All cheap: no processes are spawned.
enum SystemMonitor {
    /// Battery level and charger state. Desktop Macs report AC power and no battery.
    static func power() -> PowerSnapshot? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }

        for source in sources {
            guard let info = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any]
            else { continue }
            // "Type" / "InternalBattery" (kIOPSTypeKey / kIOPSInternalBatteryType): skip UPS units.
            if let type = info["Type"] as? String, type != "InternalBattery" { continue }
            let current = info[kIOPSCurrentCapacityKey] as? Int ?? 0
            let max = info[kIOPSMaxCapacityKey] as? Int ?? 100
            let state = info[kIOPSPowerSourceStateKey] as? String
            let percent = max > 0 ? Int((Double(current) / Double(max) * 100).rounded()) : current
            return PowerSnapshot(onACPower: state == kIOPSACPowerValue, batteryPercent: percent)
        }
        return PowerSnapshot(onACPower: true, batteryPercent: nil)
    }

    static func thermal() -> ThermalLevel {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return .nominal
        case .fair: return .fair
        case .serious: return .serious
        case .critical: return .critical
        @unknown default: return .nominal
        }
    }

    /// nil when the Mac has no lid (desktop) or the state can't be read.
    static func isLidClosed() -> Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }   // IO_OBJECT_NULL
        defer { IOObjectRelease(root) }
        let value = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString,
                                                    kCFAllocatorDefault, 0)?.takeRetainedValue()
        return value as? Bool
    }

    /// True if any non-built-in screen is attached (classic clamshell setup).
    static func hasExternalDisplay() -> Bool {
        NSScreen.screens.contains { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { return false }
            return CGDisplayIsBuiltin(CGDirectDisplayID(number.uint32Value)) == 0
        }
    }

    static func describe(_ power: PowerSnapshot?) -> String {
        guard let power, let pct = power.batteryPercent else { return "Power adapter" }
        return "Battery \(pct)% · " + (power.onACPower ? "charging" : "on battery")
    }
}
#endif
