#if DEBUG
import Foundation
import Testing
@testable import PlayBreak

@MainActor
struct DebugControlsTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func manualBreakUsesNaturalTransitionWithoutRoblox() {
        let settings = AppSettings()
        var manual = SessionManager(settings: settings, now: now)
        manual.debugTriggerBreak(at: now)
        var natural = SessionManager(settings: settings, now: now.addingTimeInterval(-settings.gameplay))
        natural.focus(true, at: now.addingTimeInterval(-settings.gameplay))
        natural.tick(now)
        #expect(manual.state == natural.state)
        #expect(manual.snapshot.breakEnd == natural.snapshot.breakEnd)
        #expect(manual.remaining == natural.remaining)
        #expect(manual.snapshot.completed == natural.snapshot.completed)
        #expect(manual.shouldEnforceBreak)
    }
    @Test func repeatedManualBreakDoesNotExtendDeadlineOrCountTwice() {
        var session = SessionManager(settings: AppSettings(), now: now)
        session.debugTriggerBreak(at: now)
        session.debugTriggerBreak(at: now.addingTimeInterval(3))
        #expect(session.snapshot.breakEnd == now.addingTimeInterval(600))
        #expect(session.snapshot.completed == 1)
    }
    @Test func manualEndUsesNaturalCompletionAndIsANoopWhenIdle() {
        var manual = SessionManager(settings: AppSettings(), now: now)
        manual.debugEndBreak(at: now)
        #expect(manual.state == .idle)
        manual.debugTriggerBreak(at: now)
        var natural = manual
        manual.debugEndBreak(at: now.addingTimeInterval(2))
        natural.tick(now.addingTimeInterval(600))
        #expect(manual.state == natural.state)
        #expect(manual.remaining == natural.remaining)
        #expect(manual.snapshot.breakEnd == nil)
        #expect(!manual.shouldEnforceBreak)
        #expect(!manual.snapshot.warned)
    }
    @Test func simulationConsumesTheRealAllowanceAndCanBeStopped() {
        let controller = AppController(initialSession: SessionManager(settings: AppSettings(), now: Date()), systemIntegrationEnabled: false, persistenceEnabled: false)
        controller.debugUseAcceleratedTimers()
        controller.debugToggleSimulation()
        #expect(controller.debugSimulating)
        #expect(controller.session.state == .playing)
        #expect(controller.robloxStatus.contains("SIMULATED"))
        #expect(controller.robloxStatus.contains("Actual: Roblox is closed"))
        controller.session.tick(Date().addingTimeInterval(4))
        #expect(controller.session.remaining < 17)
        controller.debugToggleSimulation()
        #expect(!controller.debugSimulating)
        #expect(controller.session.state == .paused)
        #expect(controller.session.remaining < 17)
    }
    @Test func simulationExpiresIntoAnEnforcedBreak() {
        var settings = AppSettings(); settings.gameplay = 20; settings.breakDuration = 10
        let initial = SessionManager(settings: settings, now: now)
        let controller = AppController(initialSession: initial, systemIntegrationEnabled: false, persistenceEnabled: false)
        controller.debugToggleSimulation()
        controller.session.tick(Date().addingTimeInterval(20))
        #expect(controller.session.state == .takingBreak)
        #expect(controller.session.shouldEnforceBreak)
    }
    @Test func controllerBreakWarningEndAndResetUseSessionState() {
        let controller = AppController(initialSession: SessionManager(settings: AppSettings(), now: Date()), systemIntegrationEnabled: false, persistenceEnabled: false)
        controller.debugTriggerWarning()
        #expect(controller.session.snapshot.warned)
        controller.debugTriggerBreak()
        #expect(controller.isBreak)
        #expect(controller.session.shouldEnforceBreak)
        controller.debugEndBreak()
        #expect(controller.session.state == .idle)
        #expect(controller.remaining == controller.configuredSettings.gameplay)
        controller.debugToggleSimulation()
        controller.debugResetSession()
        #expect(!controller.debugSimulating)
        #expect(controller.session.state == .idle)
        #expect(controller.session.remaining == controller.session.settings.gameplay)
    }
    @Test func acceleratedSettingsAndSessionNeverOverwriteProduction() throws {
        let suite = "PlayBreak.DebugTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var production = AppSettings(); production.gameplay = 1800; production.breakDuration = 900; production.warning = 90
        let initial = SessionManager(settings: production, now: Date())
        let controller = AppController(defaults: defaults, initialSession: initial, systemIntegrationEnabled: false)
        controller.persist()
        let savedSettings = try JSONDecoder().decode(AppSettings.self, from: #require(defaults.data(forKey: "settings")))
        let savedSession = try JSONDecoder().decode(SessionSnapshot.self, from: #require(defaults.data(forKey: "session")))
        controller.debugUseAcceleratedTimers()
        #expect(controller.session.settings.gameplay == 20)
        #expect(controller.session.settings.breakDuration == 10)
        #expect(controller.session.settings.warning == 5)
        controller.debugToggleSimulation()
        controller.debugTriggerBreak()
        controller.persist()
        #expect(try JSONDecoder().decode(AppSettings.self, from: #require(defaults.data(forKey: "settings"))) == savedSettings)
        #expect(try JSONDecoder().decode(SessionSnapshot.self, from: #require(defaults.data(forKey: "session"))) == savedSession)
        controller.debugUseProductionTimers()
        #expect(controller.session.settings == production)
        #expect(abs(controller.session.remaining - production.gameplay) < 0.1)
        #expect(controller.debugSessionIsolated)
        controller.persist()
        #expect(try JSONDecoder().decode(SessionSnapshot.self, from: #require(defaults.data(forKey: "session"))) == savedSession)
        let restarted = AppController(defaults: defaults, systemIntegrationEnabled: false)
        #expect(restarted.session.settings == production)
        #expect(!restarted.debugSessionIsolated)
        #expect(!restarted.isBreak)
        #expect(restarted.remaining == production.gameplay)
    }
    @Test func savingSettingsDuringAccelerationKeepsConfiguredDurations() throws {
        let suite = "PlayBreak.DebugTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let controller = AppController(defaults: defaults, initialSession: SessionManager(settings: AppSettings(), now: Date()), systemIntegrationEnabled: false)
        controller.debugUseAcceleratedTimers()
        var configured = controller.configuredSettings
        configured.gameplay = 2400; configured.message = "Stretch your legs."
        controller.save(configured)
        #expect(controller.session.settings.gameplay == 20)
        #expect(controller.session.settings.message == configured.message)
        let data = try #require(defaults.data(forKey: "settings"))
        #expect(try JSONDecoder().decode(AppSettings.self, from: data) == configured)
        controller.debugUseProductionTimers()
        #expect(controller.session.settings == configured)
    }
}
#endif
