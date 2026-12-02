import SwiftUI

struct CountdownView: View {
    let remaining: Double
    let duration: Double
    let isBreak: Bool
    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.08), lineWidth: 15)
            Circle().trim(from: 0, to: min(1, max(0, remaining / max(1, duration))))
                .stroke(isBreak ? Color.orange : Color.green, style: StrokeStyle(lineWidth: 15, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 8) {
                Image(systemName: isBreak ? "leaf.fill" : "gamecontroller.fill").font(.largeTitle)
                Text(formatTime(remaining)).font(.system(size: 46, weight: .semibold, design: .rounded)).monospacedDigit()
                Text(isBreak ? "UNTIL PLAYTIME" : "PLAYTIME LEFT").font(.caption).tracking(2)
            }
        }.frame(width: 240, height: 240).padding(12)
        .accessibilityElement(children: .combine)
    }
}
func formatTime(_ seconds: Double) -> String {
    let value = Int(ceil(max(0, seconds)))
    return String(format: "%02d:%02d", value / 60, value % 60)
}
struct ContentView: View {
    @ObservedObject var model: AppController
    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Label("PlayBreak", systemImage: "leaf.circle.fill").font(.largeTitle.bold())
                Spacer()
                Button { model.openSettings() } label: { Image(systemName: "gearshape") }.help("Parent settings")
            }
            Text("A little balance. A better play day.").foregroundStyle(.secondary)
            CountdownView(remaining: model.remaining, duration: model.duration, isBreak: model.isBreak)
            Text(model.session.state.title).font(.title2.bold()).foregroundStyle(model.isBreak ? .orange : .green)
            Text(model.robloxStatus).foregroundStyle(.secondary)
            HStack(spacing: 40) {
                VStack { Text(formatTime(model.session.snapshot.total)).font(.title2.monospacedDigit()); Text("Played today").font(.caption) }
                VStack { Text("\(model.session.snapshot.completed)").font(.title2); Text("Sessions today").font(.caption) }
            }
            Text(model.isBreak ? "Gameplay remaining: \(formatTime(model.session.remaining))" : "Break remaining: 00:00").font(.caption).foregroundStyle(.secondary)
            if !model.error.isEmpty { Text(model.error).font(.caption).foregroundStyle(.red).textSelection(.enabled) }
        }.padding(32).frame(width: 480)
    }
}
struct BreakView: View {
    @ObservedObject var model: AppController
    var body: some View {
        VStack(spacing: 20) {
            Text(model.isBreak ? "Time to take a break!" : "Ready for another adventure?").font(.largeTitle.bold())
            if model.isBreak { Text("You have been playing for \(formatTime(model.session.settings.gameplay)).") }
            CountdownView(remaining: model.remaining, duration: model.duration, isBreak: model.isBreak)
            Text(model.session.settings.message).multilineTextAlignment(.center)
            Text(model.isBreak ? "You can play Roblox again when the countdown reaches zero." : "Your break is complete. Open Roblox whenever you’re ready.").foregroundStyle(.secondary)
            if let end = model.session.snapshot.breakEnd { Text("Play again at \(end.formatted(date: .omitted, time: .shortened))").font(.headline) }
        }.padding(36).frame(width: 520)
    }
}

/// The natural warning and the Debug action share this permission-independent reminder.
struct GameplayWarningView: View {
    @ObservedObject var model: AppController
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hourglass").font(.system(size: 42)).foregroundStyle(.orange)
            Text("Playtime is almost over").font(.title.bold())
            Text("\(formatTime(model.session.remaining)) of gameplay remains.").monospacedDigit()
            Text("Find a good place to stop and get ready to rest your eyes.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(32).frame(width: 400)
    }
}

#if DEBUG
@MainActor
private func breakPreview(completed: Bool) -> AppController {
    let now = Date()
    let settings = AppSettings()
    let snapshot = SessionSnapshot(remaining: completed ? settings.gameplay : 0,
                                   breakEnd: completed ? nil : now.addingTimeInterval(420),
                                   started: !completed, day: Calendar.current.startOfDay(for: now),
                                   total: 1200, completed: 1)
    let session = SessionManager(settings: settings, snapshot: snapshot, now: now)
    return AppController(initialSession: session, systemIntegrationEnabled: false, persistenceEnabled: false)
}
#Preview("Break · seven minutes left") {
    BreakView(model: breakPreview(completed: false))
}
#Preview("Break complete · dark") {
    BreakView(model: breakPreview(completed: true)).preferredColorScheme(.dark)
}
#endif
