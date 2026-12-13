#if os(macOS)
import SwiftUI
import AwakeLidCore

/// First-run introduction: what it does → optional permission → where to find it.
struct WelcomeView: View {
    @EnvironmentObject private var controller: AwakeController
    // Same as `@State private var step = 0`. Newer SDKs implement `@State` as a macro
    // whose plugin ships only with Xcode, so plain `State` storage keeps the app
    // buildable with the Command Line Tools. SwiftUI manages it identically.
    private let stepState = State(initialValue: 0)
    private var step: Int {
        get { stepState.wrappedValue }
        nonmutating set { stepState.wrappedValue = newValue }
    }
    let onFinish: () -> Void

    private let lastStep = 2

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case 0: intro
                case 1: permission
                default: ready
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 44)
            .padding(.top, 36)

            Divider()

            HStack {
                HStack(spacing: 6) {
                    ForEach(0...lastStep, id: \.self) { index in
                        Circle()
                            .fill(index == step ? Color.accentColor : Color.primary.opacity(0.15))
                            .frame(width: 7, height: 7)
                    }
                }
                .accessibilityLabel("Step \(step + 1) of \(lastStep + 1)")
                Spacer()
                buttons
            }
            .padding(16)
        }
        .frame(width: 520, height: 540)
    }

    // MARK: Steps

    private var intro: some View {
        VStack(spacing: 22) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
            VStack(spacing: 6) {
                Text("Welcome to AwakeLid").font(.system(size: 26, weight: .bold))
                Text("Close the lid. Keep working.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 18) {
                FeatureRow(symbol: "laptopcomputer", tint: .blue,
                           title: "Keeps running with the lid closed",
                           text: "Terminals, AI agents, builds, SSH and Tailscale stay on and reachable.")
                FeatureRow(symbol: "timer", tint: .orange,
                           title: "On for as long as you need",
                           text: "Until you turn it off, a set number of hours, or a custom length.")
                FeatureRow(symbol: "shield.lefthalf.filled", tint: .green,
                           title: "Safe by default",
                           text: "Turns itself off on low battery, heat or a crash. Quitting restores normal sleep.")
            }
            .padding(.top, 6)
        }
    }

    private var permission: some View {
        VStack(spacing: 18) {
            IconTile(symbol: controller.hasPasswordlessRule ? "checkmark.shield.fill" : "lock.shield.fill",
                     tint: controller.hasPasswordlessRule ? .green : .blue, size: 64)
            Text("Let AwakeLid turn itself off safely")
                .font(.system(size: 22, weight: .bold))
                .multilineTextAlignment(.center)
            Text("With the lid closed, no one can type a password. Allow AwakeLid to run exactly two commands without one, so it can restore sleep on a timer, on low battery, on heat or after a crash.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(SudoersRule.allowedCommands.joined(separator: "\n"))
                .font(.system(.callout, design: .monospaced))
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text("You can change this anytime in Settings › Permissions.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var ready: some View {
        VStack(spacing: 18) {
            IconTile(symbol: "menubar.arrow.up.rectangle", tint: .indigo, size: 64)
            Text("You're all set").font(.system(size: 26, weight: .bold))
            Text("AwakeLid lives in your menu bar. Click the moon icon and turn on the switch before you close the lid.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Image(systemName: "moon.zzz")
                Text("Off")
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                Image(systemName: "bolt.fill").foregroundStyle(.green)
                Text("Awake")
            }
            .font(.title3)
            .padding(.top, 8)
        }
    }

    // MARK: Buttons

    @ViewBuilder private var buttons: some View {
        switch step {
        case 0:
            Button("Continue") { step = controller.hasPasswordlessRule ? 2 : 1 }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
        case 1:
            Button("Not Now") { step = 2 }
            Button("Allow…") {
                controller.setPasswordless(true)
                step = 2
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
        default:
            Button("Done") {
                controller.preferences.completedWelcome = true
                controller.preferences.offeredPasswordless = true
                onFinish()
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
        }
    }
}

private struct FeatureRow: View {
    let symbol: String
    let tint: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            IconTile(symbol: symbol, tint: tint, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
#endif
