import Foundation
import Testing
@testable import PlayBreak

@MainActor
struct PlayBreakTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func makeSession() -> SessionManager {
        var settings = AppSettings(); settings.gameplay = 20; settings.breakDuration = 10; settings.warning = 5
        return SessionManager(settings: settings, now: now)
    }
    @Test func launchStartsForegroundCountdown() {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(4))
        #expect(session.state == .playing); #expect(session.remaining == 16)
    }
    @Test func backgroundLaunchDoesNotConsumeTime() {
        var session = makeSession(); session.focus(false, at: now); session.tick(now.addingTimeInterval(50))
        #expect(session.state == .idle); #expect(session.remaining == 20)
    }
    @Test func focusLossPauses() {
        var session = makeSession(); session.focus(true, at: now); session.focus(false, at: now.addingTimeInterval(4)); session.tick(now.addingTimeInterval(50))
        #expect(session.state == .paused); #expect(session.remaining == 16)
    }
    @Test func focusResumesRemainingAllowance() {
        var session = makeSession(); session.focus(true, at: now); session.focus(false, at: now.addingTimeInterval(4)); session.focus(true, at: now.addingTimeInterval(50)); session.tick(now.addingTimeInterval(53))
        #expect(session.remaining == 13)
    }
    @Test func expirationStartsBreak() {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(20))
        #expect(session.state == .takingBreak); #expect(session.breakRemaining(at: now.addingTimeInterval(20)) == 10); #expect(session.snapshot.completed == 1)
    }
    @Test func relaunchDuringBreakRequiresEnforcement() {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(20)); session.focus(false, at: now.addingTimeInterval(21)); session.focus(true, at: now.addingTimeInterval(22))
        #expect(session.shouldEnforceBreak); #expect(session.remaining == 0)
        session.settings.enforcement = false
        #expect(!session.shouldEnforceBreak)
    }
    @Test func breakExpiresWithoutRoblox() {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(20)); session.focus(false, at: now.addingTimeInterval(21)); session.tick(now.addingTimeInterval(30))
        #expect(session.state == .idle); #expect(session.remaining == 20); #expect(!session.shouldEnforceBreak)
    }
    @Test func closingAndReopeningDoesNotReset() {
        var session = makeSession(); session.focus(true, at: now); session.focus(false, at: now.addingTimeInterval(9)); session.focus(true, at: now.addingTimeInterval(100))
        #expect(session.remaining == 11)
    }
    @Test func restartPreservesGameplayWithoutChargingDowntime() throws {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(6))
        let data = try JSONEncoder().encode(session.snapshot)
        let restored = SessionManager(settings: session.settings, snapshot: try JSONDecoder().decode(SessionSnapshot.self, from: data), now: now.addingTimeInterval(100))
        #expect(restored.state == .paused); #expect(restored.remaining == 14)
    }
    @Test func restartPreservesBreakDeadline() throws {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(20))
        let restored = SessionManager(settings: session.settings, snapshot: session.snapshot, now: now.addingTimeInterval(25))
        #expect(restored.state == .takingBreak); #expect(restored.breakRemaining(at: now.addingTimeInterval(25)) == 5)
        let expired = SessionManager(settings: session.settings, snapshot: session.snapshot, now: now.addingTimeInterval(100))
        #expect(expired.state == .idle); #expect(expired.remaining == 20)
    }
    @Test func sleepWakeDoesNotChargeSleep() {
        var session = makeSession(); session.focus(true, at: now); session.focus(false, at: now.addingTimeInterval(3)); session.focus(true, at: now.addingTimeInterval(1000)); session.tick(now.addingTimeInterval(1002))
        #expect(session.remaining == 15)
    }
    @Test func settingsPersistAcrossControllerRestarts() throws {
        let suite = "PlayBreakTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = AppController(defaults: defaults)
        var settings = AppSettings(); settings.gameplay = 600; settings.monitoring = false; settings.message = "Stretch!"
        first.save(settings)
        let second = AppController(defaults: defaults)
        #expect(second.session.settings == settings)
    }
    @Test func delayedTickUsesExactExpirationTime() {
        var session = makeSession(); session.focus(true, at: now); session.tick(now.addingTimeInterval(25))
        #expect(session.breakRemaining(at: now.addingTimeInterval(25)) == 5)
    }
    @Test func monitoringDisabledPausesWithoutCancellingBreak() {
        var session = makeSession(); session.focus(true, at: now)
        var settings = session.settings; settings.monitoring = false
        session.update(settings, at: now.addingTimeInterval(4)); session.tick(now.addingTimeInterval(15))
        #expect(session.remaining == 16); #expect(session.state == .paused)
    }
    @Test func dailyStatisticsRollOver() {
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(86400)
        var session = SessionManager(settings: AppSettings(), now: midnight.addingTimeInterval(-10))
        session.focus(true, at: midnight.addingTimeInterval(-10)); session.tick(midnight.addingTimeInterval(5))
        #expect(session.snapshot.total == 5); #expect(session.remaining == 1185)
    }
    @Test func warningPersistsAndResetsWithCycle() {
        var session = makeSession(); session.markWarned()
        let restored = SessionManager(settings: session.settings, snapshot: session.snapshot, now: now)
        #expect(restored.snapshot.warned)
        session.reset(at: now); #expect(!session.snapshot.warned)
    }
}

@MainActor
private final class FakeApplication: ManagedApplication {
    let processIdentifier: Int32
    var isTerminated = false
    let isRoblox: Bool
    var gracefulCalls = 0
    var forceCalls = 0
    var quitsGracefully = false
    init(id: Int32, roblox: Bool) { processIdentifier = id; isRoblox = roblox }
    func terminate() -> Bool { gracefulCalls += 1; isTerminated = quitsGracefully; return quitsGracefully }
    func forceTerminate() -> Bool { forceCalls += 1; isTerminated = true; return true }
}
@MainActor
struct EnforcementTests {
    @Test func relaunchIsClosedAndUnrelatedApplicationsAreUntouched() async {
        let enforcer = BreakEnforcer()
        let roblox = FakeApplication(id: 1, roblox: true)
        let unrelated = FakeApplication(id: 2, roblox: false)
        await enforcer.enforce([roblox, unrelated], stillRequired: { true }, delay: {}, failure: { Issue.record("Unexpected failure") })
        for _ in 0..<10 { await Task.yield() }
        #expect(roblox.gracefulCalls == 1); #expect(roblox.forceCalls == 1); #expect(roblox.isTerminated)
        #expect(unrelated.gracefulCalls == 0); #expect(unrelated.forceCalls == 0)
    }
    @Test func gracefulQuitDoesNotForceTerminate() async {
        let roblox = FakeApplication(id: 1, roblox: true); roblox.quitsGracefully = true
        await BreakEnforcer().enforce([roblox], stillRequired: { true }, delay: {}, failure: { Issue.record("Unexpected failure") })
        for _ in 0..<10 { await Task.yield() }
        #expect(roblox.gracefulCalls == 1); #expect(roblox.forceCalls == 0)
    }
    @Test func expiredBreakDoesNotTerminateApplications() async {
        let roblox = FakeApplication(id: 1, roblox: true)
        await BreakEnforcer().enforce([roblox], stillRequired: { false }, delay: {}, failure: {})
        #expect(roblox.gracefulCalls == 0)
    }
}

/// Uses a unique Keychain service; never reads or changes the parent's real PIN.
@MainActor
struct KeychainTests {
    @Test func pinCanBeSavedVerifiedReplacedAndRemoved() throws {
        let service = "com.kientrinh.PlayBreak.tests.\(UUID().uuidString)"
        defer { try? KeychainManager.set("", service: service) }
        #expect(try KeychainManager.read(service: service) == nil)
        try KeychainManager.set("2468", service: service)
        #expect(try KeychainManager.read(service: service)?.count == 48)
        #expect(try KeychainManager.verify("2468", service: service))
        #expect(try !KeychainManager.verify("0000", service: service))
        try KeychainManager.set("135790", service: service)
        #expect(try !KeychainManager.verify("2468", service: service))
        #expect(try KeychainManager.verify("135790", service: service))
        try KeychainManager.set("", service: service)
        #expect(try KeychainManager.read(service: service) == nil)
    }
}
