import SwiftUI

#if DEBUG
/// Development builds expose a normal app menu while Release remains a menu bar agent.
final class DebugAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }
}
#endif

@main
struct PlayBreakApp: App {
    @StateObject private var model = AppController()
    #if DEBUG
    @NSApplicationDelegateAdaptor(DebugAppDelegate.self) private var debugDelegate
    #endif
    var body: some Scene {
        #if DEBUG
        Window("PlayBreak", id: "developer-dashboard") {
            ContentView(model: model)
        }
        .commands {
            CommandMenu("Debug") { DebugMenuActions(model: model) }
            CommandGroup(replacing: .appTermination) {
                Button("Quit PlayBreak") { model.quit() }.keyboardShortcut("q")
            }
        }
        #endif
        MenuBarExtra {
            Text("PlayBreak · \(model.session.state.title)")
            Text("Remaining: \(formatTime(model.remaining))")
            #if DEBUG
            if model.debugSimulating { Text("SIMULATED Roblox activity") }
            Menu("Debug") { DebugMenuActions(model: model) }
            #endif
            Divider()
            Button("Open dashboard") { model.openDashboard() }
            if model.isBreak { Button("Show break reminder") { model.showBreak() } }
            Button("Parent settings…") { model.openSettings() }
            Divider()
            Button("Quit PlayBreak") { model.quit() }
        } label: {
            Label(statusLabel, systemImage: model.isBreak ? "leaf.fill" : "gamecontroller")
        }
    }
    private var statusLabel: String {
        #if DEBUG
        if model.debugSimulating { return "SIM · \(model.session.state.title) \(formatTime(model.remaining))" }
        #endif
        return "\(model.session.state.title) \(formatTime(model.remaining))"
    }
}
