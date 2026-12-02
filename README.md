# PlayBreak

A native macOS menu bar app that encourages healthy Roblox habits: **20 minutes of foreground gameplay**, a **one-minute warning**, then a **10-minute break**. Durations are configurable. Requires macOS 14 or later and works offline.

**Ready to install?** Download the packaged app from the [v1.0.0 release page](https://github.com/neikusc/PlayBreak/releases/tag/v1.0.0). No Xcode, cloning, or rebuilding is needed. Follow [Installing on another Mac](#installing-on-another-mac) for the steps and Gatekeeper notes.

**On this page**

- [Build on your Mac](#quick-install-from-github-build-on-your-mac)
- [Using the app](#using-the-app)
- [Release and packaging](#release-and-packaging)
- [Install a downloaded app](#installing-on-another-mac)

## Quick install from GitHub (build on your Mac)

### Requirements

Install full **Xcode** and open it once to finish setup. This project was verified with Xcode 26.6. No paid Apple Developer account is needed for a local build.

### Build and install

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

Xcode is only needed to build; the installed app runs independently with no extra dependencies.

**Build troubleshooting:** If Terminal is using Command Line Tools instead of full Xcode, select your Xcode installation under **Xcode → Settings → Locations → Command Line Tools**, then retry.

## Using the app

### Gameplay and breaks

Use the game controller/leaf icon in the menu bar to open the dashboard or **Parent settings**. Closing a window leaves monitoring running.

Gameplay counts only while Roblox is in the foreground. Switching apps or closing Roblox pauses the allowance without resetting it. During a break, PlayBreak closes Roblox if enforcement is enabled. Other apps remain available. Afterward, reopen Roblox manually.

### Parent settings and PIN

Configure durations, notifications, enforcement, the reminder message, and launch at login in **Parent settings**. Click **Save settings** to apply changes. Duration changes apply to the next cycle; reset the session to apply gameplay duration immediately.

To enable a parent PIN:

1. Enter matching **4–12 digit PINs** in the two PIN fields.
2. Click **Set PIN**. This saves immediately, independently of Save settings.
3. Look for **PIN protection is enabled**.

Settings access, saves, resets, PIN changes, and menu Quit then require authentication. The PIN is stored in Keychain. PlayBreak can still be stopped using macOS system tools.

### Login and permissions

Install in Applications before enabling launch at login. Approve notifications and Login Items in System Settings if prompted. No Accessibility or Screen Recording permission is required.

### Screenshots

Gameplay and break dashboards. The gameplay example uses developer simulation and a custom duration.

| Gameplay | Break time |
| --- | --- |
| ![PlayBreak dashboard showing remaining gameplay time](images/play_time.png) | ![PlayBreak dashboard showing the mandatory break countdown](images/break_time.png) |

The gameplay warning window:

![PlayBreak gameplay expiration warning](images/warning.png)

### Testing in Xcode

Open [PlayBreak.xcodeproj](PlayBreak.xcodeproj), select **PlayBreak → My Mac**, and Run the **Debug** configuration. Use **Debug → Accelerated Timers** and **Simulate Roblox Gameplay** to test without Roblox installed. Debug controls are excluded from Release builds.

## Release and packaging

### Create the app and ZIP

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

### Signing and compatibility

The generated app is **ad-hoc signed and not notarized**. For normal Gatekeeper acceptance when distributing a prebuilt copy, sign with a Developer ID Application certificate, enable hardened runtime, notarize, and staple before creating the final ZIP. Those steps require your own Apple Developer credentials. Do not disable Gatekeeper.

Intel and older macOS hardware have not been tested directly.

## Installing on another Mac

### Download and install

1. Open the [v1.0.0 release page](https://github.com/neikusc/PlayBreak/releases/tag/v1.0.0) and download the packaged app ZIP from **Assets**. Choose the app archive rather than GitHub's automatically generated **Source code** downloads. You can also transfer a **PlayBreak.zip** you built yourself.
2. Unzip it using Archive Utility.
3. Drag **PlayBreak.app** into **Applications** and double-click it. Quit any older running copy before replacing it.
4. Look for its menu bar icon, open **Parent settings**, configure a PIN if desired, and enable launch at login.

The destination Mac needs **macOS 14 or later**, but does not need Xcode, Python, or other development tools.

### If macOS blocks the app

A downloaded ad-hoc build may be blocked by Gatekeeper. Use a Developer ID signed and notarized copy, or [build locally](#quick-install-from-github-build-on-your-mac). Do not disable Gatekeeper.
