#if os(macOS)
import SwiftUI
import AwakeLidCore

/// The panel that opens from the menu-bar icon (styled like Control Center).
struct MenuBarView: View {
    @EnvironmentObject private var controller: AwakeController
    @AppStorage(Preferences.Key.durationChoice) private var choiceValue = DurationChoice.indefinitely.rawValue
    @AppStorage(Preferences.Key.customMinutes) private var customMinutes = CustomDuration.defaultMinutes
    @AppStorage(Preferences.Key.lidDisplay) private var lidDisplay = true

    private var choice: Binding<DurationChoice> {
        Binding(get: { DurationChoice(storedValue: choiceValue) },
                set: { choiceValue = $0.rawValue; controller.durationChanged() })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            StatusCard()
            if let notice = controller.notice {
                NoticeBanner(notice: notice) { controller.dismissNotice() }
            }
            durationSection
            Divider()
            statusRows
            Divider()
            footer
        }
        .padding(16)
        .frame(width: Theme.panelWidth)
        .onChange(of: customMinutes) { _ in controller.durationChanged() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 30, height: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("AwakeLid").font(.headline)
                Text(controller.isOn ? "Safe to close the lid" : "Mac sleeps normally")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("Keep awake", isOn: controller.isOnBinding)
                .toggleStyle(.switch)
                .labelsHidden()
                .keyboardShortcut("t")
                .accessibilityLabel("Keep Mac awake with the lid closed")
        }
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Keep awake for")
            Picker("Keep awake for", selection: choice) {
                ForEach(DurationChoice.allCases) { option in
                    Text(option.shortTitle).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if choice.wrappedValue == .custom {
                CustomDurationField(minutes: $customMinutes)
                    .font(.callout)
                    .padding(.top, 2)
            }
        }
    }

    private var statusRows: some View {
        VStack(spacing: 10) {
            if let power = controller.power {
                InfoRow(symbol: power.symbol, tint: power.tint, title: "Battery") {
                    Text(power.summary)
                }
            }
            InfoRow(symbol: "laptopcomputer", tint: .blue, title: "Display under lid") {
                Text(lidDisplay ? "Turns off" : "Stays on")
            }
            InfoRow(symbol: controller.hasPasswordlessRule ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                    tint: controller.hasPasswordlessRule ? .green : .orange,
                    title: "Safety auto-off") {
                if controller.hasPasswordlessRule {
                    Text("Active")
                } else {
                    Button("Set Up…") { WindowManager.shared.showSettings(.permissions) }
                        .buttonStyle(.link)
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Button {
                WindowManager.shared.showSettings()
            } label: {
                Label("Settings…", systemImage: "gearshape")
            }
            .keyboardShortcut(",")
            Spacer()
            Button("Quit AwakeLid") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .buttonStyle(.borderless)
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}

/// The large status card. Green gradient when awake; quiet grey when not.
struct StatusCard: View {
    @EnvironmentObject private var controller: AwakeController

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(controller.isOn ? Color.white.opacity(0.22) : Color.primary.opacity(0.08))
                    Image(systemName: controller.isOn ? "bolt.fill" : "moon.zzz.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(controller.isOn ? Color.white : Color.secondary)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 5) {
                    Text(controller.isOn ? "Awake" : "Off")
                        .font(.system(size: 17, weight: .semibold))
                    Text(subtitle(now: context.date))
                        .font(.system(size: 12).monospacedDigit())
                        .opacity(controller.isOn ? 0.9 : 1)
                        .foregroundStyle(controller.isOn ? Color.white : Color.secondary)
                    if let fraction = controller.progress(at: context.date) {
                        ProgressView(value: fraction)
                            .progressViewStyle(.linear)
                            .tint(.white)
                            .accessibilityLabel("Time elapsed")
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .foregroundStyle(controller.isOn ? Color.white : Color.primary)
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(controller.isOn ? 0 : 0.06))
            )
            .animation(.easeInOut(duration: 0.25), value: controller.isOn)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private var cardBackground: some View {
        if controller.isOn {
            Theme.awakeGradient
        } else {
            Color.primary.opacity(0.04)
        }
    }

    private func subtitle(now: Date) -> String {
        guard controller.isOn else { return "Turn on to keep working with the lid closed" }
        guard let end = controller.endsAt else { return "Until you turn it off" }
        let until = end.formatted(date: .omitted, time: .shortened)
        return "\(TimeFormat.countdown(end.timeIntervalSince(now))) left · until \(until)"
    }
}
#endif
