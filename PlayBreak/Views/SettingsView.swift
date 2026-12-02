import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var model: AppController
    @State private var draft = AppSettings()
    @State private var newPIN = ""
    @State private var confirmation = ""
    @State private var status = ""
    @State private var pinStatus = "Checking PIN status…"
    @State private var pinFeedback = ""
    @State private var showPINFeedback = false
    var body: some View {
        Form {
            Section("Play & rest") {
                Stepper("Gameplay: \(Int(draft.gameplay / 60)) minutes", value: $draft.gameplay, in: 60...7200, step: 60)
                Stepper("Break: \(Int(draft.breakDuration / 60)) minutes", value: $draft.breakDuration, in: 60...7200, step: 60)
                Stepper("Warning: \(Int(draft.warning)) seconds", value: $draft.warning, in: 0...min(600, draft.gameplay), step: 10)
                Text("Duration changes apply to the next cycle. Reset to apply gameplay duration now.").font(.caption).foregroundStyle(.secondary)
                Toggle("Monitor Roblox automatically", isOn: $draft.monitoring)
                Toggle("Close Roblox during breaks", isOn: $draft.enforcement)
                Toggle("Show notifications", isOn: $draft.notifications)
                TextField("Break reminder", text: $draft.message, axis: .vertical).lineLimit(3...5)
            }
            Section("Parent controls") {
                Label(pinStatus, systemImage: "lock.shield")
                    .font(.headline)
                SecureField("New PIN (4–12 digits)", text: $newPIN)
                SecureField("Confirm PIN", text: $confirmation)
                HStack {
                    Button("Set PIN") {
                        guard newPIN == confirmation, (4...12).contains(newPIN.count), newPIN.utf8.allSatisfy({ (48...57).contains($0) }) else {
                            reportPIN("Enter matching PINs with 4–12 digits (0–9).")
                            return
                        }
                        model.authenticate {
                            do {
                                try KeychainManager.set(newPIN)
                                guard try KeychainManager.verify(newPIN) else {
                                    reportPIN("The PIN could not be verified after saving. Please try again.")
                                    refreshPINStatus()
                                    return
                                }
                                newPIN = ""; confirmation = ""
                                refreshPINStatus()
                                reportPIN("PIN enabled. Opening settings, saving changes, resetting the session, and quitting from the menu now require your PIN.")
                            } catch { refreshPINStatus(); reportPIN("Could not save PIN: \(error.localizedDescription)") }
                        }
                    }
                    Button("Remove PIN") {
                        model.authenticate {
                            do {
                                try KeychainManager.set("")
                                refreshPINStatus()
                                reportPIN("PIN removed. Parent controls are no longer protected.")
                            } catch { reportPIN("Could not remove PIN: \(error.localizedDescription)") }
                        }
                    }
                    Button("Reset session") { model.authenticate { model.reset(); status = "Session reset." } }
                }
                Text("Parent PIN protects controls, but this app can still be stopped using macOS system tools.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Launch at login") {
                Text(loginStatus).font(.caption)
                HStack {
                    Button("Enable") { model.authenticate { do { try SMAppService.mainApp.register(); status = "Login registration requested. Check System Settings if approval is required." } catch { status = error.localizedDescription } } }
                    Button("Disable") { model.authenticate { do { try SMAppService.mainApp.unregister(); status = "Login launch disabled." } catch { status = error.localizedDescription } } }
                    Button("System Settings") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
            Text(RobloxIdentity.installedDescription).font(.caption).textSelection(.enabled)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Button("Save settings") {
                        model.authenticate {
                            draft.warning = min(draft.warning, draft.gameplay)
                            model.save(draft)
                            status = "Settings saved."
                        }
                    }.buttonStyle(.borderedProminent)

                }
                if !status.isEmpty { Text(status).font(.caption).foregroundStyle(.secondary) }
                if !model.error.isEmpty { Text(model.error).font(.caption).foregroundStyle(.red) }
            }.padding().frame(maxWidth: .infinity, alignment: .leading).background(.bar)
        }
        .formStyle(.grouped).frame(width: 580, height: 760)
        .onAppear { draft = model.configuredSettings; refreshPINStatus() }
        .alert("Parent PIN", isPresented: $showPINFeedback) {
            Button("OK", role: .cancel) { }
        } message: { Text(pinFeedback) }
    }
    private func refreshPINStatus() {
        do { pinStatus = try KeychainManager.read() == nil ? "PIN is not enabled" : "PIN protection is enabled" }
        catch { pinStatus = "PIN status unavailable"; status = "Keychain error: \(error.localizedDescription)" }
    }
    private func reportPIN(_ message: String) {
        pinFeedback = message
        status = message
        showPINFeedback = true
    }
    private var loginStatus: String {
        switch SMAppService.mainApp.status {
        case .enabled: "Enabled"
        case .requiresApproval: "Waiting for approval in System Settings"
        case .notRegistered: "Disabled"
        case .notFound: "Service unavailable; install in Applications first"
        @unknown default: "Unknown status"
        }
    }
}
