#if os(macOS)
import AppKit
import AwakeLidCore

/// AppKit lifecycle hooks the SwiftUI App protocol doesn't cover:
/// URL events, single-instance, first-run welcome, quit and shutdown.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AwakeController { .shared }

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(handleGetURL(_:withReply:)),
            forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if handOffToRunningCopy() { return }
        NSApp.setActivationPolicy(.accessory)
        controller.start()
        if !controller.preferences.completedWelcome {
            WindowManager.shared.showWelcome()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(systemWillPowerOff(_:)),
            name: NSWorkspace.willPowerOffNotification, object: nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WindowManager.shared.showSettings()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationWillTerminate(_ notification: Notification) {
        controller.prepareForQuit()
    }

    @objc private func systemWillPowerOff(_ notification: Notification) {
        controller.systemWillPowerOff()
    }

    @objc private func handleGetURL(_ event: NSAppleEventDescriptor, withReply reply: NSAppleEventDescriptor) {
        guard let text = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let url = URL(string: text),
              let command = URLCommand.parse(url) else { return }
        controller.handle(command)
    }

    /// Only one AwakeLid may run. Another copy with the same identifier gets focus and
    /// this one exits. Any other running "AwakeLid" (an older build with a different
    /// identifier) is asked to quit; its own quit handler restores sleep.
    private func handOffToRunningCopy() -> Bool {
        let me = NSRunningApplication.current
        let myID = Bundle.main.bundleIdentifier
        for other in NSWorkspace.shared.runningApplications where other != me && other.localizedName == AppInfo.name {
            if other.bundleIdentifier == myID {
                other.activate(options: [])
                NSApp.terminate(nil)
                return true
            }
            _ = other.terminate()
        }
        return false
    }
}
#endif
