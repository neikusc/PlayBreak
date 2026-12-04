<!--
Sync Impact Report (temporary; remove before committing)
Version change: unversioned scaffold → 1.0.0 (first project constitution)
Modified principles: none
Added principles: I. Backward Compatibility; II. Code Reuse; III. Modular Architecture;
  IV. Native macOS Development; V. Privacy and Offline Operation; VI. Simplicity;
  VII. Testing; VIII. Specification-First Development; IX. Documentation; X. Human Approval
Sections populated: Core Principles, PlayBreak Baseline, Development Workflow, Governance
Removed sections: none
Follow-up: TODO(RATIFICATION_DATE) — Record the original adoption date once confirmed.
-->

# PlayBreak Constitution

## Core Principles

### I. Backward Compatibility

Existing PlayBreak behavior MUST be preserved unless the reviewed specification explicitly
identifies a change. Upgrades MUST preserve existing settings, active session data, and parent
PIN access. Any approved change to stored data MUST define how older data is read or migrated
and cover that behavior with automated tests.

### II. Code Reuse

MathBreak MUST reuse PlayBreak's timers, break lifecycle, Roblox monitoring and enforcement,
and parent settings and authentication where those components already serve the requirement.
The implementation plan MUST explain any proposed replacement or duplicate path and identify
the existing behavior it will preserve.

### III. Modular Architecture

MathBreak MUST be an extension of PlayBreak with identifiable boundaries for challenge
generation, answer evaluation, presentation, and any stored progress. Session rules govern
break transitions and eligibility to resume play. Views render state and submit user actions.
macOS process and window operations remain in the existing integration layer. Challenge
generation and answer evaluation MUST be testable without SwiftUI or a running Roblox process.

### IV. Native macOS Development

Changes MUST use the existing Swift and Xcode project, SwiftUI views, and AppKit and Apple
frameworks for macOS integration. They MUST preserve the menu bar app model, existing
main-actor conventions, and support for macOS 14 and later unless a reviewed specification
and explicit architectural approval authorize a change.

### V. Privacy and Offline Operation

MathBreak MUST work offline without requiring an account or network service. Children's
answers, progress, and personal information MUST stay on the Mac and MUST be excluded from
telemetry, remote sync, and diagnostic logs. Store only the data required by the reviewed
specification. Parent PIN storage MUST continue to use Keychain.

### VI. Simplicity

Changes MUST use the smallest design that meets the approved requirements. Reuse existing
APIs and Apple frameworks where they suffice. Each new abstraction MUST have a current,
documented responsibility. The plan MUST justify added complexity against a specific requirement.

### VII. Testing

Every new behavior MUST have automated coverage, and existing PlayBreak regression suites
MUST pass before merge. Reuse Swift Testing and XCTest. Use supplied timestamps for timer
and break transition tests and fakes for process enforcement tests. When a change affects
persistence or play eligibility, tests MUST cover restoration of existing data and the
affected transition.

### VIII. Specification-First Development

The feature specification and implementation plan MUST be reviewed before implementation
begins. The specification MUST define observable behavior and acceptance criteria, including
any intended change to the PlayBreak baseline. The plan MUST map the work to existing
components, identify any data changes, and describe how the behavior will be verified.

### IX. Documentation

Specifications, implementation, automated tests, and user documentation MUST describe the
same behavior. Changes MUST update the affected artifacts together. Update the README for
user-visible changes to setup, settings, playtime, breaks, or restrictions.

### X. Human Approval

A project maintainer MUST explicitly approve every significant architectural change and
every new dependency before it is introduced. Significant changes include replacing the
session or enforcement engine, changing the supported platform baseline, or adding a new
runtime component or service. Record the decision, rationale, and compatibility impact in
the implementation plan or linked review.

## PlayBreak Baseline

PlayBreak counts configured gameplay while Roblox is in the foreground and pauses the remaining
allowance when focus is lost or Roblox closes. It warns before expiry, enforces the configured
break when enforcement is enabled, and lets the player reopen Roblox manually when the break
ends. The break deadline and remaining allowance survive a PlayBreak restart. Existing defaults
are 20 minutes of gameplay, a warning with one minute remaining, and a 10-minute break.

`SessionManager` owns timestamp-driven session transitions. `AppController` coordinates
monitoring, persistence, and effects. `AppMonitor`, `RobloxIdentity`, and `BreakEnforcer`
identify and close the Roblox desktop player. `BreakView` presents the break.
`SettingsView` and the existing authentication flow provide parent controls.
Settings and session snapshots use local `UserDefaults`, while Keychain holds the parent
PIN verifier. These responsibilities define the baseline for reviewing MathBreak integration.

## Development Workflow

1. Review the specification for acceptance criteria, effects on existing users, and offline
   data handling. If challenges affect when play can resume, specify the timer and challenge
   conditions and how they apply after reopening the reminder or restarting PlayBreak.
2. Review the implementation plan for reuse, component ownership, persistence compatibility,
   and automated coverage. Record any approvals required by Principle X before implementing.
3. Before merge, verify the feature against its acceptance criteria and record the new and
   regression test results. Review the affected specification, code, tests, and README together.

## Governance

This constitution governs PlayBreak and its MathBreak extension. Specification, plan, and
change reviews MUST verify compliance with the applicable principles and record the supporting
decisions and test evidence. Resolve conflicts with the constitution before merging.

An amendment MUST document the proposed wording, rationale, affected artifacts, and any
transition or migration work. A project maintainer MUST explicitly approve the amendment.
Preserve the original ratification date and update the last-amended date when the text changes.

Version amendments using semantic versioning. Increment MAJOR for incompatible governance
changes, MINOR for new principles or materially expanded guidance, and PATCH for wording
clarifications or other edits that preserve meaning.

**Version**: 1.0.0 | **Ratified**: TODO(RATIFICATION_DATE) | **Last Amended**: 2026-12-03
