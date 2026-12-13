#if os(macOS)
import SwiftUI
import AwakeLidCore

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, safety, permissions, about

    var id: Self { self }

    var title: String {
        switch self {
        case .general: return "General"
        case .safety: return "Safety"
        case .permissions: return "Permissions"
        case .about: return "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .safety: return "shield.lefthalf.filled"
        case .permissions: return "lock.fill"
        case .about: return "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .general: return .gray
        case .safety: return .green
        case .permissions: return .blue
        case .about: return .indigo
        }
    }
}

/// Lets other parts of the app open Settings on a specific pane.
final class SettingsRouter: ObservableObject {
    @Published var pane: SettingsPane? = .general
}

/// Settings window laid out like System Settings: sidebar on the left, grouped form on the right.
struct SettingsView: View {
    @ObservedObject var router: SettingsRouter

    var body: some View {
        HStack(spacing: 0) {
            List(SettingsPane.allCases, selection: $router.pane) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    IconTile(symbol: pane.symbol, tint: pane.tint, size: 20)
                }
                .padding(.vertical, 2)
            }
            .listStyle(.sidebar)
            .frame(width: 200)

            Divider()

            Group {
                switch router.pane ?? .general {
                case .general: GeneralPane()
                case .safety: SafetyPane()
                case .permissions: PermissionsPane()
                case .about: AboutPane()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 700, height: 500)
    }
}

/// Title + grouped form, shared by every pane.
private struct PaneScaffold<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title2.weight(.semibold))
                .padding(.horizontal, 20)
                .padding(.top, 8)
            Form { content() }
                .formStyle(.grouped)
        }
    }
}

private struct GeneralPane: View {
    @EnvironmentObject private var controller: AwakeController
    @AppStorage(Preferences.Key.durationChoice) private var choiceValue = DurationChoice.indefinitely.rawValue
    @AppStorage(Preferences.Key.customMinutes) private var customMinutes = CustomDuration.defaultMinutes
    @AppStorage(Preferences.Key.showCountdown) private var showCountdown = true

    private var choice: Binding<DurationChoice> {
        Binding(get: { DurationChoice(storedValue: choiceValue) },
                set: { choiceValue = $0.rawValue; controller.durationChanged() })
    }

    var body: some View {
        PaneScaffold(title: "General") {
            Section {
                Picker("Keep awake for", selection: choice) {
                    ForEach(DurationChoice.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                if choice.wrappedValue == .custom {
                    LabeledContent("Custom length") {
                        CustomDurationField(minutes: $customMinutes)
                    }
                }
                Toggle("Show time left in the menu bar", isOn: $showCountdown)
            } header: {
                Text("Session")
            } footer: {
                Text("Applies the next time you turn AwakeLid on. Changing it while on restarts the timer.")
                    .foregroundStyle(.secondary)
            }

            Section("Startup") {
                Toggle("Open at Login", isOn: Binding(get: { controller.opensAtLogin },
                                                      set: { controller.setOpenAtLogin($0) }))
                LabeledContent("Introduction") {
                    Button("Show Welcome…") { WindowManager.shared.showWelcome() }
                }
            }

            Section("Remote control") {
                LabeledContent("Turn on") { Text("open \"awakelid://on\"").font(.system(.callout, design: .monospaced)).textSelection(.enabled) }
                LabeledContent("Turn on for 90 min") { Text("open \"awakelid://on?minutes=90\"").font(.system(.callout, design: .monospaced)).textSelection(.enabled) }
                LabeledContent("Turn off") { Text("open \"awakelid://off\"").font(.system(.callout, design: .monospaced)).textSelection(.enabled) }
            }
        }
        .onChange(of: customMinutes) { _ in controller.durationChanged() }
    }
}

private struct SafetyPane: View {
    @AppStorage(Preferences.Key.batteryFloor) private var batteryFloor = SafetySettings.defaults.batteryFloorPercent
    @AppStorage(Preferences.Key.stopWhenUnplugged) private var stopWhenUnplugged = SafetySettings.defaults.stopWhenUnplugged
    @AppStorage(Preferences.Key.stopOnHeat) private var stopOnHeat = SafetySettings.defaults.stopOnHighTemperature
    @AppStorage(Preferences.Key.lidDisplay) private var lidDisplay = true

    var body: some View {
        PaneScaffold(title: "Safety") {
            Section {
                Picker("Turn off when battery reaches", selection: $batteryFloor) {
                    ForEach(SafetySettings.batteryFloorChoices, id: \.self) { value in
                        Text(value == 0 ? "Never" : "\(value)%").tag(value)
                    }
                }
                Toggle("Turn off when unplugged", isOn: $stopWhenUnplugged)
                Toggle("Turn off when the Mac gets too hot", isOn: $stopOnHeat)
            } header: {
                Text("Automatic turn-off")
            } footer: {
                Text("AwakeLid restores normal sleep on its own when any of these happen. This needs password-free control (Permissions), because no one can type a password with the lid closed.")
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("Turn the display off when the lid closes", isOn: $lidDisplay)
            } header: {
                Text("Display")
            } footer: {
                Text("Saves battery and keeps the Mac cooler. Skipped when an external display is connected.")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct PermissionsPane: View {
    @EnvironmentObject private var controller: AwakeController

    var body: some View {
        PaneScaffold(title: "Permissions") {
            Section {
                HStack(spacing: 14) {
                    IconTile(symbol: controller.hasPasswordlessRule ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                             tint: controller.hasPasswordlessRule ? .green : .orange, size: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(controller.hasPasswordlessRule ? "Password-free control is on" : "Password-free control is off")
                            .font(.headline)
                        Text(controller.hasPasswordlessRule
                             ? "AwakeLid can turn itself off safely, even with the lid closed."
                             : "AwakeLid asks for your password each time and can't turn itself off while you're away.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    if controller.hasPasswordlessRule {
                        Button("Turn Off…") { controller.setPasswordless(false) }
                    } else {
                        Button("Turn On…") { controller.setPasswordless(true) }
                            .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Text(SudoersRule.allowedCommands.joined(separator: "\n"))
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
            } header: {
                Text("What this allows")
            } footer: {
                Text("Only your account, only these two commands. macOS validates the rule before it is saved to \(SudoersRule.path). You type your password into macOS's own dialog; AwakeLid never sees it.")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct AboutPane: View {
    var body: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
            Text(AppInfo.name).font(.title.weight(.semibold))
            Text("Version \(AppInfo.version)").foregroundStyle(.secondary)
            Text("Keep your Mac awake with the lid closed.")
                .padding(.top, 4)
            HStack(spacing: 18) {
                if let url = URL(string: AppInfo.repositoryURL) { Link("Source Code", destination: url) }
                if let url = URL(string: AppInfo.issuesURL) { Link("Report an Issue", destination: url) }
                if let url = URL(string: AppInfo.licenseURL) { Link("MIT License", destination: url) }
            }
            .padding(.top, 6)
            Spacer()
            Text("Free and open source. Built by the AwakeLid contributors.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
    }
}
#endif
