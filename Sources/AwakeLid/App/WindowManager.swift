#if os(macOS)
import AppKit
import SwiftUI

/// Opens the Settings and Welcome windows. While one is open the app shows in the
/// Dock and the app switcher like any Mac app; when the last one closes it goes back
/// to living only in the menu bar.
@MainActor
final class WindowManager: NSObject, NSWindowDelegate {
    static let shared = WindowManager()

    let settingsRouter = SettingsRouter()
    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?

    func showSettings(_ pane: SettingsPane = .general) {
        settingsRouter.pane = pane
        if settingsWindow == nil {
            let view = SettingsView(router: settingsRouter).environmentObject(AwakeController.shared)
            settingsWindow = makeWindow(title: "AwakeLid Settings", root: view)
        }
        present(settingsWindow)
    }

    func showWelcome() {
        if welcomeWindow == nil {
            let view = WelcomeView(onFinish: { [weak self] in self?.welcomeWindow?.close() })
                .environmentObject(AwakeController.shared)
            welcomeWindow = makeWindow(title: "Welcome to AwakeLid", root: view)
        }
        present(welcomeWindow)
    }

    private func makeWindow<Content: View>(title: String, root: Content) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: root))
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    private func present(_ window: NSWindow?) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async {
            let anyOpen = [self.settingsWindow, self.welcomeWindow].contains { $0?.isVisible == true }
            if !anyOpen { NSApp.setActivationPolicy(.accessory) }
        }
    }
}
#endif
