import AppKit

/// A small system boundary allows enforcement tests to use fake applications.
@MainActor
protocol ManagedApplication: AnyObject {
    var processIdentifier: pid_t { get }
    var isTerminated: Bool { get }
    var isRoblox: Bool { get }
    func terminate() -> Bool
    func forceTerminate() -> Bool
}
extension NSRunningApplication: ManagedApplication {
    var isRoblox: Bool { RobloxIdentity.matches(self) }
}

@MainActor
final class BreakEnforcer {
    private var pending = Set<pid_t>()
    /// The caller supplies the delay so unit tests can advance immediately.
    func enforce(_ applications: [any ManagedApplication],
                 stillRequired: @escaping () -> Bool,
                 delay: @escaping () async -> Void = { try? await Task.sleep(for: .seconds(3)) },
                 failure: @escaping () -> Void) async {
        for app in applications where app.isRoblox && !app.isTerminated {
            let pid = app.processIdentifier
            guard !pending.contains(pid), stillRequired() else { continue }
            pending.insert(pid)
            _ = app.terminate()
            // Separate tasks give each process its own grace period.
            Task { @MainActor in
                await delay()
                defer { self.pending.remove(pid) }
                guard stillRequired(), !app.isTerminated, app.isRoblox else { return }
                if !app.forceTerminate() { failure() }
            }
        }
    }
}
