#if DEBUG
import SwiftUI

/// Shared by the standard application menu and the status-item dropdown.
struct DebugMenuActions: View {
    @ObservedObject var model: AppController
    var body: some View {
        Text("\(model.session.state.title) · \(formatTime(model.remaining))")
        Text(model.debugSessionIsolated ? "In-memory test session" : "Production session")
        Divider()
        Button("Trigger Break Now") { model.debugTriggerBreak() }
        Toggle("Simulate Roblox Gameplay", isOn: Binding(get: { model.debugSimulating }, set: { _ in model.debugToggleSimulation() }))
        Button("Trigger Warning") { model.debugTriggerWarning() }
        Button("End Break Now") { model.debugEndBreak() }.disabled(!model.isBreak)
        Button("Reset Session") { model.debugResetSession() }
        Divider()
        Button(model.debugAccelerated ? "✓ Accelerated Timers" : "Accelerated Timers") { model.debugUseAcceleratedTimers() }
        Button(model.debugAccelerated ? "Production Timers" : "✓ Production Timers") { model.debugUseProductionTimers() }
    }
}
#endif
