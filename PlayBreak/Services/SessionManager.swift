import Foundation

/// Pure state machine: callers supply timestamps, so tests never wait for real timers.
/// Gameplay is checkpointed only while foreground; a break uses an absolute deadline.
struct SessionManager {
    var settings: AppSettings
    private(set) var snapshot: SessionSnapshot
    private(set) var state: SessionState = .idle
    private var last: Date?
    private var active = false
    var remaining: Double { snapshot.remaining }
    var shouldEnforceBreak: Bool { state == .takingBreak && settings.enforcement }
    init(settings: AppSettings, snapshot: SessionSnapshot? = nil, now: Date) {
        self.settings = settings
        self.snapshot = snapshot ?? SessionSnapshot(remaining: settings.gameplay, day: Calendar.current.startOfDay(for: now))
        tick(now)
    }
    mutating func tick(_ now: Date) {
        let day = Calendar.current.startOfDay(for: now)
        if snapshot.day != day {
            snapshot.day = day; snapshot.total = 0; snapshot.completed = 0
        }
        var exhaustedAt: Date?
        if let last, state == .playing {
            let elapsed = min(snapshot.remaining, max(0, now.timeIntervalSince(last)))
            snapshot.remaining -= elapsed
            let consumedUntil = last.addingTimeInterval(elapsed)
            snapshot.total += max(0, consumedUntil.timeIntervalSince(max(last, day)))
            if snapshot.remaining <= 0 { exhaustedAt = consumedUntil }
        }
        if snapshot.remaining <= 0 && snapshot.breakEnd == nil {
            beginBreak(at: exhaustedAt ?? now)
        }
        if let end = snapshot.breakEnd, now >= end {
            completeBreak()
        }
        if snapshot.breakEnd != nil { state = .takingBreak }
        else if active && settings.monitoring { snapshot.started = true; state = .playing }
        else { state = snapshot.started ? .paused : .idle }
        last = now
    }
    mutating func focus(_ foreground: Bool, at now: Date) {
        tick(now)
        active = foreground
        tick(now)
    }
    mutating func update(_ value: AppSettings, at now: Date) {
        tick(now)
        settings = value
        tick(now)
    }
    mutating func markWarned() { snapshot.warned = true }
    mutating func reset(at now: Date) {
        tick(now)
        snapshot.remaining = settings.gameplay
        snapshot.breakEnd = nil
        snapshot.started = false
        snapshot.warned = false
        tick(now)
    }
    /// Both natural expiration and developer actions reach these same transitions.
    private mutating func beginBreak(at now: Date) {
        snapshot.breakEnd = now.addingTimeInterval(settings.breakDuration)
        snapshot.completed += 1
    }
    private mutating func completeBreak() {
        snapshot.breakEnd = nil
        snapshot.remaining = settings.gameplay
        snapshot.started = false
        snapshot.warned = false
    }
    #if DEBUG
    mutating func debugTriggerBreak(at now: Date) {
        tick(now)
        guard state != .takingBreak else { return }
        snapshot.remaining = 0
        tick(now)
    }
    mutating func debugEndBreak(at now: Date) {
        guard snapshot.breakEnd != nil else { return }
        snapshot.breakEnd = now
        tick(now)
    }
    #endif
    func breakRemaining(at now: Date) -> Double { max(0, snapshot.breakEnd?.timeIntervalSince(now) ?? 0) }
}
