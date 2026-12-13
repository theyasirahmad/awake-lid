#if os(macOS)
import SwiftUI
import AwakeLidCore

/// A menu-bar-only app. The panel opens from the menu-bar icon, like Control Center.
struct AwakeLidApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller = AwakeController.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(controller)
        } label: {
            MenuBarLabel(controller: controller)
        }
        .menuBarExtraStyle(.window)
    }
}

/// The icon (and optional time left) shown in the menu bar.
struct MenuBarLabel: View {
    @ObservedObject var controller: AwakeController
    @AppStorage(Preferences.Key.showCountdown) private var showCountdown = true

    var body: some View {
        Image(systemName: controller.isOn ? "bolt.fill" : "moon.zzz")
            .accessibilityLabel(controller.isOn ? "AwakeLid, on" : "AwakeLid, off")
        if controller.isOn, showCountdown, let text = controller.menuBarTimeLeft {
            Text(text)
        }
    }
}
#endif
