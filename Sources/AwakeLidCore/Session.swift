import Foundation

/// The session lengths offered in the UI: presets plus a user-defined custom length.
public enum DurationChoice: Int, CaseIterable, Identifiable, Sendable {
    case indefinitely = 0
    case oneHour = 60
    case twoHours = 120
    case fourHours = 240
    case eightHours = 480
    case custom = -1

    public var id: Int { rawValue }

    /// Compact label for segmented controls.
    public var shortTitle: String {
        switch self {
        case .indefinitely: return "∞"
        case .oneHour: return "1h"
        case .twoHours: return "2h"
        case .fourHours: return "4h"
        case .eightHours: return "8h"
        case .custom: return "Custom"
        }
    }

    /// Full label for menus and settings.
    public var title: String {
        switch self {
        case .indefinitely: return "Until turned off"
        case .oneHour: return "1 hour"
        case .twoHours: return "2 hours"
        case .fourHours: return "4 hours"
        case .eightHours: return "8 hours"
        case .custom: return "Custom"
        }
    }

    /// Minutes for this choice, or nil for "until turned off".
    public func minutes(custom: Int) -> Int? {
        switch self {
        case .indefinitely: return nil
        case .custom: return CustomDuration.clamp(custom)
        default: return rawValue
        }
    }

    /// Unknown stored values fall back to "until turned off".
    public init(storedValue: Int) {
        self = DurationChoice(rawValue: storedValue) ?? .indefinitely
    }
}

public enum CustomDuration {
    /// 1 minute to 24 hours.
    public static let range = 1...(24 * 60)
    public static let defaultMinutes = 90

    public static func clamp(_ minutes: Int) -> Int {
        min(max(minutes, range.lowerBound), range.upperBound)
    }
}

public enum TimeFormat {
    /// Short text for the menu bar: "2h 05m", "45m", "<1m".
    public static func remaining(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 { return "\(h)h " + String(format: "%02dm", m) }
        if m > 0 { return "\(m)m" }
        return "<1m"
    }

    /// Clock-style countdown: "1:42:07" or "42:07".
    public static func countdown(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds.rounded(.up)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    /// Human length: "1 hr 30 min", "45 min", "8 hr".
    public static func duration(minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        switch (h, m) {
        case (0, _): return "\(m) min"
        case (_, 0): return "\(h) hr"
        default: return "\(h) hr \(m) min"
        }
    }
}

public enum SessionProgress {
    /// Elapsed fraction of a timed session, clamped to 0...1.
    public static func fraction(start: Date, end: Date, now: Date) -> Double {
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 1 }
        return min(max(now.timeIntervalSince(start) / total, 0), 1)
    }
}

/// Commands accepted through the awakelid:// URL scheme, e.g. from a remote shell:
///   open "awakelid://on"            open "awakelid://on?minutes=90"
///   open "awakelid://off"           open "awakelid://toggle"
public enum URLCommand: Equatable, Sendable {
    case on(minutes: Int?)
    case off
    case toggle

    public static let maxMinutes = CustomDuration.range.upperBound

    public static func parse(_ url: URL) -> URLCommand? {
        guard url.scheme?.lowercased() == AppInfo.urlScheme else { return nil }
        let action = (url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))).lowercased()
        switch action {
        case "on", "start":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard let raw = items.first(where: { $0.name == "minutes" })?.value else {
                return .on(minutes: nil)
            }
            guard let m = Int(raw), (1...maxMinutes).contains(m) else { return nil }
            return .on(minutes: m)
        case "off", "stop": return .off
        case "toggle": return .toggle
        default: return nil
        }
    }
}
