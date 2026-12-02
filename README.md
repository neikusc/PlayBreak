# PlayBreak

PlayBreak is a native SwiftUI menu bar app for macOS 14+. It counts time only while the Roblox desktop player is in the foreground, then requests Roblox to quit for a mandatory break. Defaults are 20 minutes of gameplay, a one-minute warning, and a 10-minute break. No network service, Python, third-party runtime, administrator account, screen recording, or keyboard monitoring is required.

## Quick install from GitHub (build on your Mac)

You need a Mac with full **Xcode** installed and opened once to finish setup. This project was built with Xcode 26.6; use that version or a compatible Xcode version that can open the project. The resulting app requires macOS 14 or later. No paid Apple Developer account is needed for this local build.

1. Clone this repository, or choose **Code → Download ZIP** on GitHub and extract it.
2. Open Terminal in the downloaded project folder and run:

   ```sh
   ./scripts/package.sh
   ```

   If Terminal reports that the active developer directory is Command Line Tools, select your full Xcode installation under **Xcode → Settings → Locations → Command Line Tools**, then retry.

3. In Finder, open the generated `dist` folder and drag **PlayBreak.app** into **Applications**. Quit any older running copy before replacing it.
4. Double-click **Applications → PlayBreak**. Use its game controller/leaf menu bar icon to open the dashboard and **Parent settings**. Allow notifications if desired, configure a parent PIN, and enable launch at login after installation.

This creates a local, ad-hoc signed **Release** build with no developer controls. Xcode is only needed to build; the installed app runs independently. No dependencies need to be downloaded. For development instead, open [PlayBreak.xcodeproj](PlayBreak.xcodeproj), select **PlayBreak → My Mac**, and Run to get the Debug menus. See [Signing and Gatekeeper](#signing-and-gatekeeper) if you distribute a prebuilt copy to someone else.

## What to commit to GitHub

Commit the source, project configuration, tests, and build instructions:

- [PlayBreak/](PlayBreak/) — all Swift source and asset catalogs, including the app icon PNG.
- [PlayBreak.xcodeproj/](PlayBreak.xcodeproj/) — project configuration, workspace metadata, and shared schemes; exclude `xcuserdata`.
- [PlayBreakTests/](PlayBreakTests/) and [PlayBreakUITests/](PlayBreakUITests/).
- [scripts/](scripts/), [README.md](README.md), and [.gitignore](.gitignore).
- [spec_instruction.md](spec_instruction.md), if you want to share the original specification.

Do not commit generated `build/`, `dist/`, `DerivedData/`, logs, test results, or personal Xcode `xcuserdata/` files. The ignore rules cover these. Parent PINs and settings are stored outside the repository in Keychain and UserDefaults; do not export them. Keep signing certificates, private keys, and notarization credentials out of Git. If generated files were already tracked, ignore rules do not remove them from Git's index.

From the repository root, stage the intended files explicitly:

```sh
git add .gitignore README.md PlayBreak PlayBreak.xcodeproj PlayBreakTests PlayBreakUITests scripts spec_instruction.md
git diff --cached --stat
git commit -m "Add PlayBreak macOS application"
```

Review the staged files before committing, then push to your GitHub repository. Friends building from source do not need the generated app or ZIP committed; prebuilt ZIPs can be attached separately to GitHub Releases.

## Using the app

Double-click PlayBreak. The dashboard opens on first launch. After that, use the game controller/leaf icon in the menu bar to open the dashboard, settings, or break reminder. Closing a window leaves monitoring running. Other applications remain usable during breaks. Roblox is never automatically launched.

Parent settings control durations, notifications, monitoring, enforcement, reminder text, login registration, and session reset. Save changes explicitly. Duration changes apply to the next cycle; reset to apply a new gameplay duration immediately. An existing break retains its original deadline. Disabling monitoring pauses gameplay accounting; an already-active break continues, and its enforcement has a separate switch.

Set an optional 4–12 digit parent PIN in settings: enter the same digits (0–9) in New PIN and Confirm PIN, then click **Set PIN**. This saves immediately, independently of **Save settings**. A dialog confirms success or explains the error; **PIN protection is enabled** appears above the fields only when a Keychain entry exists. The app verifies the newly saved PIN before confirming success. To check protection, click **Reset session** and cancel the PIN prompt, or close settings and reopen it from the menu. Editing a draft toggle does not apply a change; clicking **Save settings** prompts for the PIN before applying it. Settings saves, session resets, PIN changes/removal, login changes, and menu Quit require authentication once a PIN exists. Merely opening settings also requires authentication. The PIN is represented by a random salt and SHA-256 digest stored in Keychain, never UserDefaults. There is no recovery backdoor. This is a family habit aid, not tamper-proof parental control: the same macOS account can terminate the app or alter its preferences using system tools.

Launch at login uses `SMAppService.mainApp`. Install in Applications before registering. System Settings → General → Login Items may require approval; the settings window includes a shortcut. Registration is managed by macOS, rather than a second preferences flag that could become out of sync.

## Architecture and Swift tour

Xcode uses filesystem-synchronized target groups. Swift files inside `PlayBreak/` automatically belong to the app target, and files inside `PlayBreakTests/` belong to the unit test target.

- [PlayBreakApp.swift](PlayBreak/PlayBreakApp.swift) declares the SwiftUI menu bar scene. `@StateObject` owns the shared observable controller for the app lifetime.
- [AppSettings.swift](PlayBreak/Models/AppSettings.swift) defines Codable settings, session states, and the persisted snapshot. Codable provides JSON encoding without an external library.
- [SessionManager.swift](PlayBreak/Services/SessionManager.swift) is the deterministic state machine. Each operation receives a `Date`; tests advance time without sleeping. It does not depend on AppKit or Roblox.
- [DebugMenuActions.swift](PlayBreak/Views/DebugMenuActions.swift) defines the shared Debug-only actions for the application menu and status dropdown.
- [AppController.swift](PlayBreak/Services/AppController.swift) is the MainActor view model/coordinator. `@Published` causes SwiftUI to redraw. It persists settings and checkpoints, owns windows, schedules warnings, and coordinates system services.
- [SystemServices.swift](PlayBreak/Services/SystemServices.swift) contains NSWorkspace event monitoring, bundle identity validation, and Keychain storage. NSWorkspace reports launch, quit, activation, hide, sleep, and wake events.
- [BreakEnforcer.swift](PlayBreak/Services/BreakEnforcer.swift) requests graceful termination, waits three seconds, then force-terminates only a still-running, revalidated Roblox process if the break is still enforced. A protocol lets tests substitute fake applications.
- [ContentView.swift](PlayBreak/ContentView.swift) contains the dashboard, circular countdown, and friendly break reminder. System colors support light and dark appearances; green means playtime and orange means break.
- [SettingsView.swift](PlayBreak/Views/SettingsView.swift) edits a draft, authenticates changes, and uses the native ServiceManagement login API.

`@MainActor` keeps UI and state mutation on the main thread. A one-second timer refreshes the display, persists a checkpoint, and provides an enforcement safety check; workspace notifications drive immediate foreground and application lifecycle changes. There is no process suspension, keystroke access, or screenshot collection.

## Session state machine

| State | Meaning | Next event |
| --- | --- | --- |
| Idle | Fresh allowance, Roblox not active | Foreground Roblox → Playing |
| Playing | Foreground gameplay consumes allowance | Focus loss/quit/sleep → Paused; allowance exhausted → Break |
| Paused | Partial allowance retained | Foreground Roblox → Playing |
| Break | Fixed absolute break deadline | Deadline reached → Idle, or Playing if Roblox remains foreground with enforcement disabled |

Foreground elapsed time uses timestamp differences, not a decrementing integer. Closing/reopening Roblox does not reset the allowance. Sleep first checkpoints and pauses gameplay; wake rechecks foreground state. A break uses a persisted absolute deadline and continues while asleep or while PlayBreak is stopped. Restarting resumes the saved allowance without charging unobserved downtime; an expired break restores a fresh allowance. Daily statistics use local calendar midnight.

UserDefaults stores settings, remaining allowance, warning delivery state, break deadline, and daily statistics. The one-second checkpoint means an abrupt process kill can lose up to roughly one second of accounting; a force kill or machine power loss can also prevent the latest preferences write from reaching disk. PlayBreak cannot measure foreground activity while it is stopped. Changing the system clock can affect timing.

## Building and testing

Open [PlayBreak.xcodeproj](PlayBreak.xcodeproj) in Xcode. Select the PlayBreak scheme and My Mac, then Run. The project targets macOS 14, uses native SDK frameworks, and disables App Sandbox because sandboxed applications cannot reliably terminate other apps. No Accessibility or Automation permission is requested. Allow notifications when macOS asks; they can be managed in System Settings → Notifications. Denying notifications does not disable the countdown or break reminder.

From the repository root:

```sh
xcodebuild -project PlayBreak.xcodeproj -scheme PlayBreak \
  -configuration Debug -derivedDataPath build \
  -destination 'platform=macOS' -only-testing:PlayBreakTests \
  test CODE_SIGN_IDENTITY=-
```

The unit tests include an isolated Keychain round-trip (save, correct/incorrect PIN verification, replacement, and removal) using a unique test service that never changes the real parent PIN. They also cover foreground start/pause/resume, close/reopen, expiration, breaks without Roblox, restart recovery, sleep/wake, settings persistence, midnight rollover, delayed ticks, warning persistence, and mocked graceful/forced termination with unrelated-app exclusion. Test hosts disable real monitoring and notifications. Debug-specific tests additionally cover manual/natural transition equivalence, repeat-trigger behavior, simulation, early break completion, and production settings/session isolation. Template UI test targets are not included in that unit-test command; live UI and real Roblox integration require a manual check.

### Developer Debug menu in Xcode

1. Open the project in Xcode and select the **PlayBreak** scheme and **My Mac**.
2. In **Product → Scheme → Edit Scheme → Run → Info**, select the **Debug** build configuration, then Run (⌘R).
3. Debug builds open a dashboard and show a normal Dock/application menu. With PlayBreak active, choose **Debug** in the macOS application menu bar. The same actions are available from **PlayBreak’s menu bar icon → Debug**.
4. Show Xcode's debug console with **View → Debug Area → Activate Console**. Lines beginning `[PlayBreak Debug]` report state, remaining MM:SS, actual/simulated activity, timer preset, and session isolation. Updates are printed when these values change, normally once per second.

| Debug action | Behavior |
| --- | --- |
| Trigger Break Now | Exhausts the allowance through `SessionManager.tick`, entering the actual `takingBreak` state. Opens/reopens the break reminder without Roblox. Repeating it during a break does not extend the deadline or count a second session. |
| Simulate Roblox Gameplay | Toggle a synthetic foreground signal on/off. The ordinary foreground state machine consumes gameplay time and starts a real break at expiration. The dashboard, dropdown, status label (`SIM`), and console identify simulation separately from actual Roblox activity. Monitoring must be enabled; sleep still pauses gameplay. |
| Trigger Warning | Shows the same warning window and notification used at the gameplay warning threshold, regardless of the current remaining allowance. Marks this cycle's warning as delivered, avoiding a duplicate automatic warning. The window works even when notifications are denied or disabled. |
| End Break Now | Moves the current break deadline to now and uses the ordinary completion transition. Restores the allowance and sends the completion notification. If simulation remains enabled, gameplay resumes on the next refresh. Disabled when there is no break. |
| Reset Session | Stops simulation, resets the allowance and warning marker, and clears the break. Real foreground Roblox can immediately resume tracking. Daily totals are retained, as with the parent reset. |
| Accelerated Timers | Uses 20-second gameplay, a 10-second break, and a 5-second warning, then resets the test cycle. |
| Production Timers | Restores the durations configured in parent settings (not hard-coded defaults), then resets the test cycle. Simulation remains as selected. |

Suggested manual test: select **Accelerated Timers**, enable **Simulate Roblox Gameplay**, and watch the warning at five seconds remaining and the break at zero. Use **End Break Now** to skip the wait, or disable simulation and select **Trigger Break Now** to inspect a break without Roblox installed. Test **Trigger Warning** independently of the countdown. Open the SwiftUI Canvas for `ContentView.swift` to inspect **Break · seven minutes left** and **Break complete · dark** previews. Preview controllers use mock session snapshots with all system integration and persistence disabled.

The first Debug action checkpoints the current production session, then isolates the test session in memory until the app is restarted. Synthetic gameplay, break deadlines, warnings, and daily totals are not written over the production session. Both timer presets affect only this in-memory test session. **Production Timers does not exit isolation**; restarting restores the saved production session, whose break deadline continues to elapse normally. Parent settings continue to show and save configured production values, and changing them during acceleration leaves the 20s/10s/5s override active until Production Timers is selected. Debug actions do not change the parent PIN or login registration.

Debug actions intentionally bypass parent authentication for developer testing. **Real Roblox enforcement still applies**: while any break is active, including a manually triggered or simulated break, the regular enforcer requests real Roblox to quit and handles real relaunches, provided break enforcement is enabled in settings. Simulation never launches Roblox or targets unrelated applications.

All developer menus, actions, timer overrides, simulation code, console logging, regular-app activation policy, and preview fixtures are guarded by `#if DEBUG`. Release retains the menu bar agent behavior and contains no developer controls. The prior settings “20s / 10s test cycle” button has been removed because it wrote short durations into production preferences.

Manual acceptance check:

1. Launch Roblox and confirm the dashboard changes to Playing and counts down.
2. Switch to another app or minimize Roblox; confirm Paused. Close/reopen Roblox and verify the allowance is retained.
3. At expiration, verify the reminder appears and Roblox quits. Reopen Roblox during the break and verify it quits again. Other apps should remain usable.
4. Dismiss the reminder and dashboard; verify the menu bar countdown continues.
5. Sleep/wake and restart PlayBreak during both gameplay and break; check recovery.
6. Verify warning and completion notifications, PIN rejection/acceptance, dark appearance, and login launch after installation.

Roblox identity is checked against the player identifier `com.roblox.RobloxPlayer`, the actual running bundle's identifier, and its `RobloxPlayer` executable metadata. Settings shows the installed bundle identifier and path resolved by Launch Services. Roblox Studio and browser tabs are not targeted. This build machine did not have Roblox at `/Applications/Roblox.app`; actual vendor integration has not been certified here. If Roblox changes its bundle metadata, review `RobloxIdentity` before updating the match. Matching metadata is not a cryptographic proof of vendor identity.

## Release and packaging

Run:

```sh
./scripts/package.sh
```

The script builds optimized Release code for **arm64 and x86_64**, verifies its ad-hoc signature, copies the application bundle, and uses `ditto` to create and check a transferable ZIP:

```text
dist/
├── PlayBreak.app
└── PlayBreak.zip
```

All Swift files are compiled into the executable. The bundle includes its Info.plist and compiled asset catalog/app icon. Swift uses the operating system's libraries; destination Macs do not need Xcode or a development environment. Intel and older macOS hardware were not available for live testing. The minimum OS is macOS 14; compilation for both architectures is not equivalent to testing both machines.

### Signing and Gatekeeper

The generated bundle is **ad-hoc signed and not notarized**. That signature validates bundle integrity locally but does not establish a trusted publisher. macOS may block a downloaded copy on another Mac. Do not disable Gatekeeper. For dependable transfer/distribution, use an Apple Developer account, sign with a Developer ID Application certificate and hardened runtime, notarize, and staple before making the final ZIP:

```sh
codesign --force --options runtime --timestamp \
  --sign 'Developer ID Application: YOUR NAME (TEAMID)' dist/PlayBreak.app
ditto -c -k --sequesterRsrc --keepParent dist/PlayBreak.app dist/PlayBreak-notarization.zip
xcrun notarytool submit dist/PlayBreak-notarization.zip --keychain-profile YOUR_PROFILE --wait
xcrun stapler staple dist/PlayBreak.app
codesign --verify --deep --strict dist/PlayBreak.app
spctl --assess --type execute --verbose dist/PlayBreak.app
ditto -c -k --sequesterRsrc --keepParent dist/PlayBreak.app dist/PlayBreak.zip
```

Provide your own certificate/profile; credentials are not part of this repository. Notarization requires Apple's service, but PlayBreak itself works offline. App Store sandbox distribution is not supported by this implementation. Login registration and Keychain behavior should be rechecked with the final stable signing identity; changing signing identities may cause Keychain access prompts.

## Installing on another Mac

Transfer `dist/PlayBreak.zip`, unzip it using Archive Utility, drag PlayBreak.app into Applications, and double-click it. Look for the leaf/game controller in the menu bar. Use a Developer ID signed and notarized build for normal Gatekeeper acceptance. For a personally reviewed unsigned build, macOS may offer its standard Open Anyway approval in Privacy & Security; organizational policy may disallow this. Never disable macOS security protections. Enable launch at login from parent settings after installation.

## Troubleshooting and limitations

- **No window or Dock icon:** This is a menu bar agent. Open its dashboard using its menu bar item. On first launch the dashboard opens automatically.
- **Roblox is not detected:** Install and launch the desktop player. Check the installed metadata in settings. Studio, browser games, renamed executables, and future identifier changes are not supported automatically.
- **Roblox does not close:** Ensure break enforcement is enabled. Graceful quit has a three-second grace period before force termination. A failure appears on the dashboard. Force termination can discard unsaved in-app work. Processes belonging to other users cannot be controlled.
- **No notification:** Check macOS notification authorization and Focus settings. The break window and menu bar remain available. Notification permission requests may be suppressed in unsigned/development environments.
- **Login launch disabled:** Move the app to Applications, enable it in settings, and approve it in Login Items. App relocation or signing changes can invalidate registration.
- **Settings or PIN:** Changes need Save; PIN changes have separate buttons. Keychain errors are displayed rather than silently bypassing authentication. Forgotten PINs require deliberate account-level Keychain maintenance outside the app.
- **App can be stopped:** A normal per-user app cannot prevent Activity Monitor termination, account changes, preferences edits, or clock changes. This app is not a device-management or Screen Time replacement.
- **Restarts and sleep:** Unobserved gameplay while PlayBreak is not running is not charged. Break deadlines still elapse. During a power failure the most recent checkpoint may be lost.
- **UI testing:** Automated tests validate state and fake-process enforcement. Notification delivery, actual Roblox termination, Keychain prompts, login launch, and other-machine Gatekeeper acceptance need manual testing with the final signed application.
