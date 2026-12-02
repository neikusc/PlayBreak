# Project: PlayBreak — macOS Parental Screen Time Application

## 1. Objective

Build a native macOS application named **PlayBreak** using Swift and SwiftUI. The application is designed to help my son develop healthy gaming habits by automatically monitoring Roblox usage and enforcing periodic breaks.

I have already created a macOS App project in Xcode using Swift and SwiftUI.

I have extensive programming experience in Python but am new to Swift and macOS application development. Keep the code clean, modular, well-documented, and easy to understand and maintain.

## 2. Technology Requirements

- Programming language: Swift.
- User interface: SwiftUI.
- Application monitoring and management: AppKit and NSWorkspace.
- Timer and session management: Foundation.
- Persistent settings: UserDefaults.
- Use native macOS frameworks whenever possible.
- Do not use third-party libraries unless absolutely necessary.
- Do not require Python, external runtimes, cloud services, databases, or internet connectivity for PlayBreak itself.
- Support Apple Silicon Macs.
- Support Intel Macs through a Universal Binary if feasible.
- Target macOS 14 or later.

## 3. Functional Requirements

### 3.1. Automatic Roblox Detection

The application should:

- Run continuously in the background while the user is logged in.
- Automatically detect when the Roblox desktop application is launched.
- Detect whether Roblox is the foreground application.
- Use NSWorkspace notifications whenever possible instead of excessive polling.
- Identify Roblox using its bundle identifier and other appropriate application metadata.
- Verify the actual Roblox bundle identifier rather than relying exclusively on an assumed identifier.
- Automatically start tracking gameplay when Roblox becomes active.
- Pause gameplay tracking when Roblox is no longer the foreground application.
- Resume the remaining gameplay time when Roblox becomes active again.
- Do not monitor keystrokes, capture screenshots, or collect personal information.

### 3.2. Gameplay and Break Cycle

Implement the following default cycle:

1. Allow Roblox gameplay for 20 minutes.
2. Display a warning when only 1 minute of gameplay remains.
3. When the gameplay allowance expires, initiate a mandatory 10-minute break.
4. During the break, prevent Roblox from remaining open by requesting it to quit whenever it is launched.
5. After the break ends, allow another 20-minute gameplay session.
6. Repeat this cycle automatically.

Closing and reopening Roblox must not reset the remaining gameplay allowance.

The break countdown should continue regardless of whether Roblox is running.

After the break ends, do not automatically launch Roblox. Allow the user to reopen it manually.

### 3.3. Break Enforcement

When the gameplay allowance expires:

- Attempt to gracefully terminate Roblox using NSRunningApplication.
- If graceful termination fails, handle the failure appropriately and use force termination only when necessary.
- Display a prominent break reminder window.
- Monitor Roblox launch events during the break and close Roblox if the user attempts to reopen it.
- Never terminate unrelated applications.
- Do not prevent the user from using other applications for educational purposes.

The application should not freeze or suspend the Roblox process.

### 3.4. Break Reminder

Display a friendly, visually appealing reminder window containing the following message:

**Time to take a break!**

You have been playing for 20 minutes.

Give your eyes some rest. Read a book, stretch your body, drink some water, or look outside.

You can play Roblox again when the countdown reaches zero.

The reminder window should include:

- A large countdown timer in MM:SS format.
- A circular progress indicator.
- A friendly icon or illustration using SF Symbols.
- A clear indication of when gameplay will be allowed again.
- A notification when the break is completed.

The reminder window may be minimized or dismissed, but doing so must not cancel the break.

### 3.5. Menu Bar Application

The application should primarily run as a macOS menu bar application.

The menu bar should display:

- An application icon.
- Current status: Idle, Playing, Paused, or Break.
- Remaining gameplay or break time.
- An option to open the main dashboard.
- An option to open settings.
- An option to quit PlayBreak.

Closing the main application window must not stop background monitoring.

### 3.6. Main Dashboard

Create a simple, modern SwiftUI dashboard displaying:

- Application name: PlayBreak.
- Current Roblox status.
- Current session state.
- Remaining gameplay time.
- Remaining break time.
- Total gameplay time today.
- Number of completed gameplay sessions today.
- A circular countdown progress indicator.
- A button to open settings.

Use green to indicate gameplay is allowed and orange to indicate a mandatory break.

Support macOS light and dark appearances.

### 3.7. Parent Settings

Provide a settings window that allows the parent to configure:

- Gameplay duration, default 20 minutes.
- Break duration, default 10 minutes.
- Warning time, default 1 minute.
- Enable or disable automatic Roblox monitoring.
- Enable or disable break enforcement.
- Enable or disable notifications.
- Launch PlayBreak automatically when the user logs in.
- Customize the break reminder message.
- Reset the current session.

Persist these settings using UserDefaults.

If implementing launch at login, use the native ServiceManagement framework and SMAppService.

### 3.8. Parent Authentication

Implement an optional parent PIN to protect:

- Changes to settings.
- Disabling monitoring.
- Disabling break enforcement.
- Resetting the current session.
- Quitting through the application's menu.

Store the PIN securely using the macOS Keychain rather than plaintext UserDefaults.

Do not claim that this provides tamper-proof protection. A normal macOS application can still potentially be terminated through system tools.

## 4. Application Architecture

Use a modular architecture following SwiftUI and MVVM principles.

Suggested project structure:

```text
PlayBreak/
├── PlayBreakApp.swift
├── Models/
│   ├── SessionState.swift
│   └── AppSettings.swift
├── Services/
│   ├── AppMonitor.swift
│   ├── AppController.swift
│   ├── SessionManager.swift
│   ├── SettingsManager.swift
│   ├── NotificationManager.swift
│   ├── LaunchAtLoginManager.swift
│   └── KeychainManager.swift
├── ViewModels/
│   └── DashboardViewModel.swift
├── Views/
│   ├── ContentView.swift
│   ├── BreakView.swift
│   ├── MenuBarView.swift
│   ├── SettingsView.swift
│   ├── ParentAuthenticationView.swift
│   └── CountdownView.swift
├── Assets.xcassets
└── README.md
```

Adjust the structure if necessary, but maintain a clear separation between business logic, system integration, and user interface.

## 5. Session State Management

Implement a finite-state machine with the following states:

- `idle`: Roblox is not running and no active session exists.
- `playing`: Roblox is active and gameplay time is being consumed.
- `paused`: Roblox is closed or is no longer in the foreground, but unused gameplay time remains.
- `takingBreak`: Gameplay allowance has expired and the mandatory break is active.

Ensure that state transitions are predictable and testable.

Use timestamps and elapsed-time calculations rather than relying exclusively on decrementing a counter every second.

Handle the following scenarios correctly:

- Roblox is closed and reopened.
- Roblox is minimized.
- The user switches to another application.
- The computer enters sleep mode.
- The computer wakes from sleep.
- PlayBreak is restarted.
- Roblox is launched during a mandatory break.
- The main dashboard window is closed.
- The computer is restarted.

Persist sufficient session information so that restarting PlayBreak does not automatically reset the gameplay allowance or cancel a mandatory break.

## 6. Code Quality Requirements

- Follow modern Swift coding conventions.
- Use appropriate Swift concurrency and MainActor isolation.
- Avoid unnecessary CPU and memory consumption.
- Avoid unnecessary background polling.
- Handle errors gracefully.
- Avoid force unwrapping whenever possible.
- Document important classes, methods, and architectural decisions.
- Explain macOS-specific APIs in comments where appropriate.
- Do not request administrator privileges unless genuinely necessary.
- Request only the permissions required for the application.
- Do not introduce private or undocumented Apple APIs.
- Review the existing Xcode project before modifying files.
- Ensure newly created Swift files are included in the appropriate build target.

## 7. Testing Requirements

Create unit tests for the session management logic.

Test at least the following scenarios:

1. Roblox launches and the gameplay countdown starts.
2. Roblox loses foreground focus and the gameplay countdown pauses.
3. Roblox becomes active again and the countdown resumes.
4. The gameplay allowance expires and the break starts.
5. Roblox cannot remain open during the break.
6. The break expires and gameplay becomes available again.
7. Closing and reopening Roblox does not reset the timer.
8. Restarting PlayBreak preserves the current session.
9. Sleep and wake events do not incorrectly consume gameplay time.
10. Parent settings persist across application restarts.

Provide a development or debug mode with shortened durations, such as 20 seconds of gameplay and 10 seconds of break time, so I can test the complete cycle quickly.

Use mock application-monitoring and clock dependencies where appropriate so unit tests do not require Roblox to be installed.

## 8. Build and Distribution Requirements

The final application must be a standalone macOS application bundle:

```text
PlayBreak.app
```

I must be able to copy the application to another compatible Mac and launch it by double-clicking it.

The destination Mac should not require:

- Xcode.
- Swift development tools.
- Python.
- External libraries.
- Any additional development environment.

Please complete the following:

1. Configure the Xcode project for Release builds.
2. Configure Apple Silicon support and Universal Binary support if feasible.
3. Build the application using Xcode or xcodebuild.
4. Resolve all compilation errors.
5. Run the available unit tests.
6. Verify that the application bundle contains all required resources.
7. Create a distribution directory containing PlayBreak.app.
8. Create a single transferable ZIP archive named PlayBreak.zip that preserves the macOS application bundle structure.
9. Optionally provide PlayBreak.dmg as a distribution alternative.
10. Explain how to install and launch the application on another Mac.

The expected distribution structure is:

```text
dist/
├── PlayBreak.app
└── PlayBreak.zip
```

Document any code-signing, notarization, Gatekeeper, sandbox, permission, or macOS compatibility limitations.

Do not disable macOS security protections or require the destination Mac to disable Gatekeeper.

## 9. Documentation

Create a README.md containing:

- Project overview.
- Application architecture.
- Explanation of the important Swift files.
- Explanation of the session state machine.
- Instructions for building and running in Xcode.
- Instructions for testing.
- Instructions for creating a Release build.
- Instructions for packaging and distributing the application.
- Instructions for installing it on another Mac.
- Required macOS permissions.
- Known limitations.
- Troubleshooting instructions.

## 10. Implementation Strategy

Implement the application incrementally in the following phases:

**Phase 1:** Basic SwiftUI dashboard and session countdown timer.

**Phase 2:** Roblox detection and application monitoring.

**Phase 3:** Gameplay and break state management.

**Phase 4:** Roblox termination and break enforcement.

**Phase 5:** Break reminder window and menu bar integration.

**Phase 6:** Persistent settings and session recovery.

**Phase 7:** Parent authentication and launch at login.

**Phase 8:** Unit testing, Release build, and application packaging.

Prioritize a working MVP before implementing advanced features.

After each phase, compile the project and resolve any errors before proceeding.

Do not merely provide code snippets or implementation suggestions. Create and modify the actual project files, compile the application, run the tests, and produce the final distributable application.

At the end, summarize what was implemented, report the build and test results, identify any remaining limitations, and provide the exact paths to PlayBreak.app and PlayBreak.zip.