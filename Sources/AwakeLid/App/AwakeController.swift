#if os(macOS)
import AppKit
import SwiftUI
import ServiceManagement
import os
import AwakeLidCore

let log = Logger(subsystem: AppInfo.bundleIdentifier, category: "app")

/// The single source of truth. Views read its published state and call its actions;
/// nothing else touches pmset.
@MainActor
final class AwakeController: NSObject, ObservableObject {
    static let shared = AwakeController()

    struct Notice: Equatable {
        enum Kind { case info, warning }
        let kind: Kind
        let text: String
        static func info(_ text: String) -> Notice { Notice(kind: .info, text: text) }
        static func warning(_ text: String) -> Notice { Notice(kind: .warning, text: text) }
    }

    // MARK: Published state

    @Published private(set) var isOn = false
    @Published private(set) var startedAt: Date?
    @Published private(set) var endsAt: Date?
    @Published private(set) var notice: Notice?
    @Published private(set) var power: PowerSnapshot?
    @Published private(set) var hasPasswordlessRule = false
    @Published private(set) var opensAtLogin = false

    let preferences = Preferences()

    private let sleepControl = SleepController(escalator: AdminPrompt())
    private let notifier = Notifier()
    private var caffeinate: Process?
    private var watchdog: Process?
    private var timer: Timer?
    private var ticks = 0
    private var lidWasClosed = false
    private var poweringOff = false
    private var unresolvedStop: StopReason?

    // MARK: Derived state for views

    var menuBarTimeLeft: String? { endsAt.map { TimeFormat.remaining($0.timeIntervalSinceNow) } }

    func progress(at date: Date) -> Double? {
        guard let startedAt, let endsAt else { return nil }
        return SessionProgress.fraction(start: startedAt, end: endsAt, now: date)
    }

    /// Two-way binding for the main switch. The change is deferred one run-loop turn
    /// so the macOS password dialog never appears in the middle of a SwiftUI update.
    var isOnBinding: Binding<Bool> {
        Binding(
            get: { self.isOn },
            set: { wantsOn in
                DispatchQueue.main.async {
                    if wantsOn { self.turnOn(minutes: self.preferences.selectedMinutes) } else { self.turnOff() }
                }
            })
    }

    // MARK: Lifecycle

    func start() {
        recoverPreviousSession()
        refreshStatus()
        let t = Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(tick),
                                     userInfo: nil, repeats: true)
        t.tolerance = 0.5
        timer = t
        log.info("AwakeLid \(AppInfo.version, privacy: .public) started")
    }

    func systemWillPowerOff() { poweringOff = true }

    func prepareForQuit() {
        if isOn, sleepControl.setSleepDisabled(false, allowPrompt: !poweringOff) {
            preferences.sessionActive = false
        }
        // If that failed, sessionActive stays true and the next launch restores sleep.
        stopHelpers()
    }

    // MARK: Actions

    func toggle() {
        if isOn { turnOff() } else { turnOn(minutes: preferences.selectedMinutes) }
    }

    /// Called when the user picks another length. A running session restarts its timer.
    func durationChanged() {
        guard isOn else { return }
        arm(minutes: preferences.selectedMinutes)
    }

    func turnOn(minutes: Int?, interactive: Bool = true) {
        if interactive { offerPasswordlessOnce() }
        guard sleepControl.setSleepDisabled(true, allowPrompt: interactive) else {
            notice = interactive
                ? .warning("Nothing changed: permission was not given.")
                : .warning("Can't turn on without a password. Turn on password-free control in Settings.")
            return
        }
        isOn = true
        arm(minutes: minutes)
        preferences.sessionActive = true
        lidWasClosed = SystemMonitor.isLidClosed() ?? false
        unresolvedStop = nil
        notice = nil
        startHelpers()
        notifier.requestAuthorization()
        log.info("ON (minutes: \(minutes ?? 0))")
    }

    @discardableResult
    func turnOff(reason: StopReason? = nil, interactive: Bool = true) -> Bool {
        guard isOn else { return true }
        guard sleepControl.setSleepDisabled(false, allowPrompt: interactive) else {
            if let reason, unresolvedStop != reason {
                unresolvedStop = reason
                notifier.post(title: "AwakeLid needs you",
                              body: reason.message + " Open AwakeLid and turn it off.")
            }
            notice = .warning(interactive
                ? "Still on: permission was not given."
                : "Needs your password to turn off. Open AwakeLid and turn it off.")
            return false
        }
        isOn = false
        startedAt = nil
        endsAt = nil
        unresolvedStop = nil
        preferences.sessionActive = false
        stopHelpers()
        notice = reason.map { Notice.info($0.message) }
        if let reason { notifier.post(title: "AwakeLid is off", body: reason.message) }
        log.info("OFF (\(reason?.message ?? "by user", privacy: .public))")
        return true
    }

    func handle(_ command: URLCommand) {
        // URL commands often come from a remote shell, so they never open a password dialog.
        switch command {
        case .on(let minutes): turnOn(minutes: minutes ?? preferences.selectedMinutes, interactive: false)
        case .off: turnOff(interactive: false)
        case .toggle:
            if isOn { turnOff(interactive: false) } else { turnOn(minutes: preferences.selectedMinutes, interactive: false) }
        }
    }

    func dismissNotice() { notice = nil }

    /// Installs or removes the two-command sudoers rule. Returns true if the rule is now installed.
    @discardableResult
    func setPasswordless(_ enabled: Bool) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        preferences.offeredPasswordless = true
        if enabled, !hasPasswordlessRule {
            switch PasswordlessMode.install() {
            case .success:
                notice = .info("Password-free control is on. Safety auto-off is fully active.")
                if isOn { startWatchdog() }
            case .failure(.unsupportedUsername):
                notice = .warning("Your account name has unusual characters, so the rule wasn't added.")
            case .failure(.cancelledOrInvalid):
                break
            }
        } else if !enabled, hasPasswordlessRule {
            if PasswordlessMode.remove() {
                stopWatchdog()
                notice = .info("Password-free control is off.")
            }
        }
        refreshStatus()
        return hasPasswordlessRule
    }

    func setOpenAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            notice = .warning("Open at Login: \(error.localizedDescription)")
        }
        refreshStatus()
    }

    // MARK: Background loop (every 2 s)

    @objc private func tick() {
        ticks += 1
        if ticks % 15 == 0 { syncWithSystem() }   // spawn pmset only every 30 s
        refreshStatus()
        guard isOn else { return }
        handleLid()
        if let reason = SafetyPolicy.stopReason(settings: preferences.safety, power: power,
                                                 thermal: SystemMonitor.thermal(),
                                                 now: Date(), endsAt: endsAt) {
            turnOff(reason: reason, interactive: false)
        } else {
            objectWillChange.send()   // keeps the menu-bar countdown fresh
        }
    }

    private func refreshStatus() {
        let newPower = SystemMonitor.power()
        if newPower != power { power = newPower }
        let rule = sleepControl.hasPasswordlessRule
        if rule != hasPasswordlessRule { hasPasswordlessRule = rule }
        let login = SMAppService.mainApp.status == .enabled
        if login != opensAtLogin { opensAtLogin = login }
    }

    private func arm(minutes: Int?) {
        let now = Date()
        startedAt = minutes == nil ? nil : now
        endsAt = minutes.map { now.addingTimeInterval(TimeInterval($0 * 60)) }
    }

    /// When the lid closes with no external display, turn the panel off so it doesn't
    /// stay lit (and warm) under the lid. Network, terminals and agents keep running.
    private func handleLid() {
        guard let closed = SystemMonitor.isLidClosed() else { return }
        if closed, !lidWasClosed, preferences.sleepDisplayWhenLidClosed, !SystemMonitor.hasExternalDisplay() {
            sleepControl.sleepDisplayNow()
            log.info("Lid closed: display turned off")
        }
        lidWasClosed = closed
    }

    /// Something else (a terminal, another app) may have changed pmset.
    private func syncWithSystem() {
        let disabled = sleepControl.isSleepDisabled
        if isOn, !disabled {
            isOn = false
            startedAt = nil
            endsAt = nil
            preferences.sessionActive = false
            stopHelpers()
            notice = .info("Normal sleep was restored outside AwakeLid.")
        } else if !isOn, disabled {
            adoptExistingSession()
            notice = .warning("Sleep was turned off outside AwakeLid. Turn AwakeLid off to restore it.")
        }
    }

    // MARK: Startup recovery

    private func recoverPreviousSession() {
        let disabled = sleepControl.isSleepDisabled
        if preferences.sessionActive, disabled {
            // The last run ended without cleaning up (crash, force quit, power loss).
            if sleepControl.setSleepDisabled(false, allowPrompt: true) {
                preferences.sessionActive = false
                notice = .info("Restored normal sleep left over from last time.")
            } else {
                adoptExistingSession()
                notice = .warning("Sleep is still off from last time. Turn AwakeLid off to restore it.")
            }
        } else if disabled {
            adoptExistingSession()
            notice = .warning("Sleep was already off when AwakeLid started.")
        } else {
            preferences.sessionActive = false
        }
    }

    private func adoptExistingSession() {
        isOn = true
        startedAt = nil
        endsAt = nil
        preferences.sessionActive = true
        startHelpers()
    }

    // MARK: Password-free offer (once)

    private func offerPasswordlessOnce() {
        guard !hasPasswordlessRule, !preferences.offeredPasswordless else { return }
        preferences.offeredPasswordless = true
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Let AwakeLid turn itself off safely?"
        alert.informativeText = """
        With the lid closed, no one is there to type a password. To turn off by itself \
        (timer, low battery, heat, or after a crash), AwakeLid needs a rule that allows only \
        “pmset -a disablesleep 0” and “1” without a password. You can remove it in Settings at any time.
        """
        alert.addButton(withTitle: "Allow")
        alert.addButton(withTitle: "Not Now")
        if alert.runModal() == .alertFirstButtonReturn { setPasswordless(true) }
    }

    // MARK: Helper processes

    private func startHelpers() {
        startCaffeinate()
        startWatchdog()
    }

    private func stopHelpers() {
        caffeinate?.terminate()
        caffeinate = nil
        stopWatchdog()
    }

    /// Belt and braces alongside pmset. `-w <pid>` makes caffeinate exit if AwakeLid dies.
    private func startCaffeinate() {
        guard caffeinate == nil else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = ["-ims", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        do { try p.run(); caffeinate = p } catch { log.error("caffeinate failed: \(error.localizedDescription)") }
    }

    /// Restores sleep if AwakeLid crashes or is force-quit while on. Needs the
    /// password-free rule, because nobody can answer a dialog after a crash.
    private func startWatchdog() {
        guard watchdog == nil, sleepControl.hasPasswordlessRule else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", Watchdog.script(appPID: ProcessInfo.processInfo.processIdentifier)]
        do { try p.run(); watchdog = p } catch { log.error("watchdog failed: \(error.localizedDescription)") }
    }

    private func stopWatchdog() {
        watchdog?.terminate()
        watchdog = nil
    }
}
#endif
