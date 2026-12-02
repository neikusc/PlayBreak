# PlayBreak

A native macOS menu bar app that encourages healthy Roblox habits: 20 minutes of foreground gameplay, a one-minute warning, then a 10-minute break. Durations are configurable. Requires macOS 14 or later; works offline.

**Download and install without building:** Visit the [v1.0.0 release page](https://github.com/neikusc/PlayBreak/releases/tag/v1.0.0) and download the packaged app from **Assets**. Unzip it, drag **PlayBreak.app** into **Applications**, and launch it. Choose the app archive rather than GitHub's automatically generated **Source code** downloads. No Xcode, cloning, or rebuilding is needed. See [Installing on another Mac](#installing-on-another-mac) for installation and Gatekeeper notes.

## Quick install from GitHub (build on your Mac)

Prefer to build it yourself? Follow these steps instead of downloading the packaged release.

Install full **Xcode** and open it once to finish setup. This project was verified with Xcode 26.6. No paid Apple Developer account is needed for a local build.

1. Clone the repository, or choose **Code → Download ZIP** on GitHub and extract it:

   ```sh
   git clone https://github.com/neikusc/PlayBreak.git
   cd PlayBreak
   ```

2. In Terminal, from the project folder, run:

   ```sh
   ./scripts/package.sh
   ```

3. Drag the generated **dist/PlayBreak.app** into **Applications**, then double-click it. Quit any older running copy before replacing it.

If Terminal is using Command Line Tools instead of full Xcode, select your Xcode installation under **Xcode → Settings → Locations → Command Line Tools**, then retry. Xcode is only needed to build; the installed app runs independently with no extra dependencies.

## Using the app

- Use the game controller/leaf icon in the menu bar to open the dashboard or **Parent settings**. Closing a window leaves monitoring running.
- Gameplay counts only while Roblox is in the foreground. Switching apps or closing Roblox pauses the allowance without resetting it.
- During a break, PlayBreak closes Roblox if enforcement is enabled. Other apps remain available. Afterward, reopen Roblox manually.
- In settings, configure durations, notifications, enforcement, the reminder message, and launch at login. Click **Save settings** to apply changes. Duration changes apply to the next cycle; reset the session to apply gameplay duration immediately.
- To enable a parent PIN, enter matching 4–12 digit PINs and click **Set PIN**. This saves immediately. Look for **PIN protection is enabled**. Settings access, saves, resets, PIN changes, and menu Quit then require authentication. The PIN is stored in Keychain; PlayBreak can still be stopped using macOS system tools.
- Install in Applications before enabling launch at login. Approve notifications and Login Items in System Settings if prompted. No Accessibility or Screen Recording permission is required.

Gameplay and break dashboards (the gameplay example uses developer simulation and a custom duration):

| Gameplay | Break time |
| --- | --- |
| ![PlayBreak dashboard showing remaining gameplay time](images/play_time.png) | ![PlayBreak dashboard showing the mandatory break countdown](images/break_time.png) |

The gameplay warning window:

![PlayBreak gameplay expiration warning](images/warning.png)

For manual testing in Xcode, open [PlayBreak.xcodeproj](PlayBreak.xcodeproj), select **PlayBreak → My Mac**, and Run the **Debug** configuration. Use **Debug → Accelerated Timers** and **Simulate Roblox Gameplay** to test without Roblox installed. Debug controls are excluded from Release builds.

## Release and packaging

From the project folder, run:

```sh
./scripts/package.sh
```

The script builds a Universal Release app for Apple Silicon and Intel, verifies its ad-hoc signature, and checks the ZIP archive:

```text
dist/
├── PlayBreak.app
└── PlayBreak.zip
```

Build outputs are ignored by Git. To share a prebuilt version, attach the ZIP to a GitHub Release.

The generated app is **ad-hoc signed and not notarized**. For normal Gatekeeper acceptance when distributing a prebuilt copy, sign with a Developer ID Application certificate, enable hardened runtime, notarize, and staple before creating the final ZIP. Those steps require your own Apple Developer credentials. Do not disable Gatekeeper. Intel and older macOS hardware have not been tested directly.

## Installing on another Mac

1. Download the packaged app ZIP from the [v1.0.0 release page](https://github.com/neikusc/PlayBreak/releases/tag/v1.0.0), or transfer a **PlayBreak.zip** you built yourself. Unzip it using Archive Utility.
2. Drag **PlayBreak.app** into **Applications** and double-click it.
3. Look for its menu bar icon, open **Parent settings**, configure a PIN if desired, and enable launch at login.

The destination Mac needs macOS 14 or later, but does not need Xcode, Python, or other development tools. A downloaded ad-hoc build may be blocked by Gatekeeper; use a Developer ID signed and notarized copy, or build locally using the instructions above.
