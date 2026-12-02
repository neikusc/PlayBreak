import SwiftUI
import AppKit
import Combine
import UserNotifications

@MainActor
final class AppController: ObservableObject {
    @Published var session: SessionManager
    /// The settings editor always edits production values, never a debug timer override.
    @Published private(set) var configuredSettings: AppSettings
    @Published var error = ""
    @Published var robloxStatus = "Waiting for Roblox"
    private let defaults: UserDefaults
    private let systemIntegrationEnabled: Bool
    private let persistenceEnabled: Bool
    private var timer: Timer?
    private var monitor: AppMonitor?
    private var sleeping = false
    private let enforcer = BreakEnforcer()
    private var launchObserver: NSObjectProtocol?
    private var windows: [String: NSWindow] = [:]
    #if DEBUG
    @Published private(set) var debugSimulating = false
    @Published private(set) var debugAccelerated = false
    @Published private(set) var debugSessionIsolated = false
    private var lastDebugLog = ""
    #endif
    var isBreak: Bool { session.state == .takingBreak }
    var remaining: Double { isBreak ? session.breakRemaining(at: Date()) : session.remaining }
    var duration: Double { isBreak ? session.settings.breakDuration : session.settings.gameplay }

    /// Tests and previews inject a session and disable system integration and persistence.
    init(defaults: UserDefaults = .standard, initialSession: SessionManager? = nil,
         systemIntegrationEnabled: Bool = true, persistenceEnabled: Bool = true) {
        self.defaults = defaults
        self.persistenceEnabled = persistenceEnabled
        let isTestHost = NSClassFromString("XCTestCase") != nil || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        self.systemIntegrationEnabled = systemIntegrationEnabled && !isTestHost && ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
        let settings = initialSession?.settings ?? defaults.data(forKey: "settings").flatMap { try? JSONDecoder().decode(AppSettings.self, from: $0) } ?? AppSettings()
        let snapshot = defaults.data(forKey: "session").flatMap { try? JSONDecoder().decode(SessionSnapshot.self, from: $0) }
        configuredSettings = settings
        session = initialSession ?? SessionManager(settings: settings, snapshot: snapshot, now: Date())
        guard self.systemIntegrationEnabled else { return }
        launchObserver = NotificationCenter.default.addObserver(forName: NSApplication.didFinishLaunchingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                #if !DEBUG
                if !self.defaults.bool(forKey: "hasLaunched") { self.openDashboard() }
                #endif
                self.defaults.set(true, forKey: "hasLaunched")
            }
        }
        monitor = AppMonitor(change: { [weak self] in self?.refresh() }, sleep: { [weak self] in
            guard let self else { return }
            self.session.focus(false, at: Date()); self.sleeping = true; self.persist()
        }, wake: { [weak self] in self?.sleeping = false; self?.refresh() })
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        if settings.notifications { requestNotifications() }
        refresh()
        if isBreak { showBreak() }
    }
    func persist() {
        guard persistenceEnabled else { return }
        defaults.set(try? JSONEncoder().encode(configuredSettings), forKey: "settings")
        #if DEBUG
        // A short test allowance must never leak into the persisted production session.
        guard !debugSessionIsolated else { return }
        #endif
        defaults.set(try? JSONEncoder().encode(session.snapshot), forKey: "session")
    }
    func refresh() {
        guard systemIntegrationEnabled else { return }
        let workspace = NSWorkspace.shared
        let running = workspace.runningApplications.filter(RobloxIdentity.matches)
        let actualActive = workspace.frontmostApplication.map(RobloxIdentity.matches) ?? false
        applyActivity(actualActive: actualActive, actualRunning: !running.isEmpty, at: Date())
    }
    /// Workspace events and simulated activity feed the very same foreground state machine.
    private func applyActivity(actualActive: Bool, actualRunning: Bool, at now: Date) {
        var effectiveActive = actualActive
        let actualStatus = actualRunning ? (actualActive ? "Roblox is in the foreground" : "Roblox is in the background") : "Roblox is closed"
        robloxStatus = actualStatus
        #if DEBUG
        if debugSimulating {
            effectiveActive = true
            robloxStatus = "SIMULATED Roblox foreground · Actual: \(actualStatus)"
        }
        #endif
        if !session.settings.monitoring { robloxStatus += " · Monitoring disabled" }
        updateSession(at: now) { $0.focus(effectiveActive && !sleeping, at: now) }
    }
    /// All transitions, including developer actions, share reminder, warning and enforcement effects.
    private func updateSession(at now: Date, mutation: (inout SessionManager) -> Void) {
        let wasBreak = isBreak
        mutation(&session)
        if isBreak && !wasBreak {
            windows["warning"]?.close()
            if systemIntegrationEnabled { showBreak() }
            notify("Time to take a break!", body: session.settings.message)
        }
        if wasBreak && !isBreak { notify("Break complete", body: "You can open Roblox again when you’re ready.") }
        if session.state == .playing && !session.snapshot.warned && session.remaining <= session.settings.warning {
            displayGameplayWarning()
        }
        enforceBreak()
        persist()
        #if DEBUG
        logDebugState(at: now)
        #endif
    }
    private func enforceBreak() {
        guard systemIntegrationEnabled, session.shouldEnforceBreak else { return }
        // Always inspect real processes, even when foreground activity is simulated.
        let running = NSWorkspace.shared.runningApplications.filter(RobloxIdentity.matches)
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.enforcer.enforce(running, stillRequired: { [weak self] in self?.session.shouldEnforceBreak ?? false }, failure: { [weak self] in self?.error = "Roblox could not be closed. Please quit it manually." })
        }
    }
    private func displayGameplayWarning() {
        session.markWarned()
        if systemIntegrationEnabled { show("warning", title: "Playtime is almost over") { GameplayWarningView(model: self) } }
        notify("Playtime is almost over", body: "\(formatTime(session.remaining)) of gameplay remains.")
    }
    func requestNotifications() {
        guard systemIntegrationEnabled else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
    private func notify(_ title: String, body: String) {
        guard systemIntegrationEnabled, session.settings.notifications else { return }
        let content = UNMutableNotificationContent(); content.title = title; content.body = body; content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
    func save(_ settings: AppSettings) {
        configuredSettings = settings
        var effectiveSettings = settings
        #if DEBUG
        if debugAccelerated { effectiveSettings = accelerated(settings) }
        #endif
        let now = Date()
        updateSession(at: now) { $0.update(effectiveSettings, at: now) }
        if settings.notifications { requestNotifications() }
        refresh()
    }
    func reset() {
        let now = Date()
        updateSession(at: now) { $0.reset(at: now) }
        refresh()
    }
    func show<V: View>(_ id: String, title: String, content: () -> V) {
        if let window = windows[id] { window.makeKeyAndOrderFront(nil) }
        else {
            let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = title; window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: content())
            window.center(); windows[id] = window; window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }
    func openDashboard() { show("dashboard", title: "PlayBreak") { ContentView(model: self) } }
    func showBreak() { show("break", title: "Time to take a break!") { BreakView(model: self) } }
    func openSettings() { authenticate { self.show("settings", title: "Parent settings") { SettingsView(model: self) } } }
    func quit() { authenticate { self.session.focus(false, at: Date()); self.persist(); NSApp.terminate(nil) } }
    func authenticate(action: @escaping () -> Void) {
        do {
            guard try KeychainManager.read() != nil else { action(); return }
            let alert = NSAlert(); alert.messageText = "Parent PIN required"; alert.addButton(withTitle: "Unlock"); alert.addButton(withTitle: "Cancel")
            let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24)); alert.accessoryView = field
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn {
                if try KeychainManager.verify(field.stringValue) { action() } else { error = "Incorrect parent PIN." }
            }
        } catch { self.error = "Keychain unavailable: \(error.localizedDescription)" }
    }

    #if DEBUG
    private func isolateDebugSession() {
        guard !debugSessionIsolated else { return }
        // Checkpoint production once before any synthetic activity or timer modification.
        let now = Date()
        updateSession(at: now) { $0.focus(false, at: now) }
        debugSessionIsolated = true
    }
    private func accelerated(_ settings: AppSettings) -> AppSettings {
        var result = settings
        result.gameplay = 20; result.breakDuration = 10; result.warning = 5
        return result
    }
    func debugTriggerBreak() {
        isolateDebugSession()
        let now = Date()
        updateSession(at: now) { $0.debugTriggerBreak(at: now) }
        // Repeat clicks reopen a dismissed reminder without extending the deadline.
        if systemIntegrationEnabled { showBreak() }
    }
    func debugToggleSimulation() {
        isolateDebugSession()
        debugSimulating.toggle()
        debugRefreshActivity()
    }
    func debugTriggerWarning() {
        isolateDebugSession()
        displayGameplayWarning()
        persist()
        logDebugState(at: Date())
    }
    func debugEndBreak() {
        isolateDebugSession()
        let now = Date()
        updateSession(at: now) { $0.debugEndBreak(at: now) }
    }
    func debugResetSession() {
        isolateDebugSession()
        debugSimulating = false
        session.focus(false, at: Date())
        reset()
    }
    func debugUseAcceleratedTimers() { debugUseTimers(accelerated: true) }
    func debugUseProductionTimers() { debugUseTimers(accelerated: false) }
    private func debugUseTimers(accelerated: Bool) {
        isolateDebugSession()
        debugAccelerated = accelerated
        let settings = accelerated ? self.accelerated(configuredSettings) : configuredSettings
        let now = Date()
        updateSession(at: now) {
            $0.update(settings, at: now)
            $0.reset(at: now)
        }
        debugRefreshActivity()
    }
    private func debugRefreshActivity() {
        if systemIntegrationEnabled { refresh() }
        else { applyActivity(actualActive: false, actualRunning: false, at: Date()) }
    }
    private func logDebugState(at now: Date) {
        let time = isBreak ? session.breakRemaining(at: now) : session.remaining
        let message = "[PlayBreak Debug] state=\(session.state.rawValue) remaining=\(formatTime(time)) source=\(debugSimulating ? "SIMULATED" : "actual workspace") timers=\(debugAccelerated ? "accelerated" : "production") isolated=\(debugSessionIsolated)"
        guard message != lastDebugLog else { return }
        lastDebugLog = message
        print(message)
    }
    #endif
}
