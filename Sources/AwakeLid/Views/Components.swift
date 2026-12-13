#if os(macOS)
import SwiftUI
import AwakeLidCore

/// Design tokens. Native system colors and type everywhere; one brand accent.
enum Theme {
    /// Brand green → teal, used only for the "awake" state.
    static let awakeGradient = LinearGradient(
        colors: [Color(red: 0.16, green: 0.78, blue: 0.50), Color(red: 0.04, green: 0.57, blue: 0.56)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardRadius: CGFloat = 12
    static let panelWidth: CGFloat = 320
}

/// A rounded, colored square with a white SF Symbol, as used in System Settings.
struct IconTile: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Small uppercase caption above a group.
struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.secondary)
    }
}

/// One status line: icon tile, title, value on the right.
struct InfoRow<Trailing: View>: View {
    let symbol: String
    let tint: Color
    let title: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 10) {
            IconTile(symbol: symbol, tint: tint)
            Text(title)
            Spacer(minLength: 8)
            trailing()
                .foregroundStyle(.secondary)
        }
        .font(.callout)
        .accessibilityElement(children: .combine)
    }
}

/// Hours + minutes steppers for a custom session length (1 min to 24 h).
struct CustomDurationField: View {
    @Binding var minutes: Int

    private var hours: Binding<Int> {
        Binding(get: { minutes / 60 },
                set: { minutes = CustomDuration.clamp($0 * 60 + minutes % 60) })
    }

    private var mins: Binding<Int> {
        Binding(get: { minutes % 60 },
                set: { minutes = CustomDuration.clamp((minutes / 60) * 60 + $0) })
    }

    var body: some View {
        HStack(spacing: 14) {
            Stepper(value: hours, in: 0...24) {
                Text("\(minutes / 60) hr").monospacedDigit()
            }
            Stepper(value: mins, in: 0...55, step: 5) {
                Text("\(minutes % 60) min").monospacedDigit()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Custom length, \(TimeFormat.duration(minutes: minutes))")
    }
}

/// Inline message with an icon and a close button.
struct NoticeBanner: View {
    let notice: AwakeController.Notice
    let onDismiss: () -> Void

    private var color: Color { notice.kind == .warning ? .orange : .accentColor }
    private var symbol: String { notice.kind == .warning ? "exclamationmark.triangle.fill" : "info.circle.fill" }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(notice.text)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: onDismiss) {
                Image(systemName: "xmark").font(.caption2.weight(.bold))
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Dismiss")
        }
        .padding(10)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

extension PowerSnapshot {
    var symbol: String {
        guard let pct = batteryPercent else { return "bolt.fill" }
        if onACPower { return "battery.100.bolt" }
        switch pct {
        case 88...: return "battery.100"
        case 63..<88: return "battery.75"
        case 38..<63: return "battery.50"
        case 13..<38: return "battery.25"
        default: return "battery.0"
        }
    }

    var tint: Color {
        guard let pct = batteryPercent, !onACPower else { return .green }
        return pct <= 20 ? .red : .green
    }

    var summary: String {
        guard let pct = batteryPercent else { return "Power adapter" }
        return "\(pct)% · " + (onACPower ? "Charging" : "On battery")
    }
}
#endif
