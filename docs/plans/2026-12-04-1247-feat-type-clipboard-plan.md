---
title: Type Clipboard into KVM Panes - Plan
type: feat
date: 2026-12-04
topic: type-clipboard
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Type Clipboard into KVM Panes - Plan

## Goal Capsule

- **Objective:** Text dictated with Wispr Flow on the local Mac, or any text on the local clipboard, lands in the focused field of the remote machine shown in a CometWall pane, instead of a lone `v`.
- **Means:** CometWall turns ⌘V in a pane into typed key presses of the clipboard text.
- **Product authority:** Tim (owner and only user).
- **Open blockers:** None.
- **Execution profile:** Native macOS change; unit tests run locally, end-to-end checks need Tim on a real Comet.
- **Stop conditions:** Stop and report if synthesized key events do not reach the remote (Assumptions), rather than switching to the Comet Toolbox path.

---

## Product Contract

### Summary

A "Type Clipboard on ⌘V" menu option, on by default. While it is on, ⌘V in a pane types the local clipboard into the remote machine as key presses, with line breaks sent as Shift+Return. Turning it off restores today's behavior.

### Problem Frame

Wispr Flow inserts a transcript by placing it on the local clipboard and sending ⌘V to the frontmost app. In CometWall that app is a GL.iNet Comet KVM console in a web view. The Comet forwards key presses to the target as USB keyboard input and never reads the browser clipboard, so the remote receives `v` and the dictation is lost.

Remote Wispr, which fixed this for Apple Screen Sharing, does not help here: it relies on the remote client syncing the clipboard and then sends ⌘V on the remote side, and it only arms when Screen Sharing is frontmost. The Comet has no clipboard sync. Its only text path is the Toolbox "Paste to Remote Device" button, which needs manual steps and has a reported long-text bug on RM10 firmware V1.10.0.

### Key Decisions

- **CometWall types the text itself rather than driving the Comet's Paste to Remote Device.** Independent of the Comet page markup and its long-text bug. Governs R1, R5. (session-settled: user-directed — chosen over filling the Comet Toolbox clipboard box and clicking Paste to Remote Device, or that with a typing fallback: vendor UI can change and has a known long-text bug)
- **A menu toggle gates the behavior; CometWall does not try to detect Wispr.** CometWall cannot reliably tell Wispr's ⌘V from a manual one, so every ⌘V in a pane types while the toggle is on. Governs R2, R3. (session-settled: user-directed — chosen over always-on with no toggle, and over typing only after a detected Wispr dictation: less predictable)
- **Line breaks are always typed as Shift+Return.** The remote field type cannot be seen from CometWall; Shift+Return is a new line in Claude Code and chat apps and a line break in documents, and never sends a message early. Governs R6. (session-settled: user-directed — chosen over a per-pane setting and over a second shortcut for plain Return)
- **Typographic punctuation is normalized; other untypeable characters are skipped and reported.** Dictation output often contains curly quotes and long dashes that a US keyboard cannot type directly. Governs R7, R8.

### Requirements

**Trigger and scope**

- R1. While "Type Clipboard on ⌘V" is on, ⌘V in a pane types the plain-text contents of the local clipboard into that pane as key presses.
- R2. The option is a menu item, on by default, and its state persists across launches.
- R3. While the option is off, ⌘V in a pane behaves exactly as it does today.
- R4. When the focused element of the pane's own page is an editable field (such as the KVM login box), ⌘V pastes normally into that field and nothing is typed to the remote.

**Typing**

- R5. Characters are typed in order at a steady pace that the Comet relays without dropping or reordering keys.
- R6. Each line break in the clipboard text is typed as Shift+Return.
- R7. Curly single and double quotes, en and em dashes, and the ellipsis character are typed as their plain ASCII equivalents (`'`, `"`, `-`, `...`).
- R8. Characters that have no key on a US keyboard layout after R7 (emoji, accented letters, other symbols) are skipped, and CometWall shows how many were skipped once typing finishes.
- R9. Pressing Esc while typing is in progress stops typing immediately; the characters already sent stay on the remote.
- R10. A new ⌘V while typing is in progress does not start a second interleaved typing run.

### Acceptance Examples

- AE1. **Covers R1, R6.** Given the option is on and the remote has Claude Code focused, when Wispr dictates two sentences with a line break between them, then both sentences appear in the Claude Code input on two lines and nothing is submitted.
- AE2. **Covers R4.** Given a pane showing the Comet login page with the password box focused, when Tim presses ⌘V, then the clipboard pastes into the password box and no keys reach the remote.
- AE3. **Covers R3.** Given the option is off, when Wispr dictates into a pane, then the remote receives a `v` as it does today.
- AE4. **Covers R7, R8.** Given clipboard text `“Ship it” — now 🚀`, when ⌘V types it, then the remote receives `"Ship it" - now ` and CometWall reports 1 character skipped.
- AE5. **Covers R9.** Given a 2,000-character clipboard is being typed, when Tim presses Esc halfway, then typing stops and no further characters arrive.

### Scope Boundaries

- Detecting the remote app or field type to choose line-break behavior (not observable through the KVM).
- Using or automating the Comet's Toolbox Paste to Remote Device.
- Per-pane line-break settings or a second shortcut for plain Return.
- Remote keyboard layouts other than US.
- Copying text from the remote back to the local clipboard.
- Changes to Wispr Flow or Remote Wispr.

### Dependencies / Assumptions

- The remote machine uses a US keyboard layout; on other layouts some symbols would type incorrectly.
- In a plain terminal shell, Shift+Return still executes the line; multi-line text typed there runs each line. Accepted.

### Outstanding Questions

**Deferred to Implementation**

- The exact typing pace the Comet relays reliably, measured against a real Comet (starting value in KTD5).

Resolved in planning: progress and the skipped count show as a tile banner (KTD6).

### Sources / Research

- Pane web views: `CometWall/Panes.swift` (no key or clipboard handling today).
- Wispr Flow remote desktop guidance: https://docs.wisprflow.ai/articles/7336156466-use-flow-with-remote-desktops-citrix-rdp-vdi
- Remote Wispr design and its Screen Sharing dependence: https://github.com/robertjordanjr/remote-wispr (README, docs/adapting-targets.md)
- Comet Toolbox clipboard: https://docs.gl-inet.com/kvm/en/user_guide/gl-rm1/console_guide/ ; long-text bug: https://forum.gl-inet.com/t/clipboard-paste-functionality-broken-on-rm10rc/69471

---

## Planning Contract

Product Contract preserved from the brainstorm: R1 to R10, AE1 to AE5 and the four Key Decisions keep their IDs and meaning. Planning resolves the second deferred question (where status shows, KTD6) and gives the first (typing pace) a starting value that execution tunes on a real Comet (KTD5).

### Key Technical Decisions

- KTD1. **Intercept ⌘V in a `WKWebView` subclass.** Each pane's web view becomes a `PaneWebView` that overrides `performKeyEquivalent` for ⌘V with exactly the Command modifier, and only when the window is key and its first responder is this view (or a descendant). Every other key equivalent, and ⌘V aimed at another pane, goes to `super`; all panes stay mounted (hidden tiles are only transparent), so without this check the first pane in view order would take every ⌘V. Implements R1, R3 and inherits the Key Decision governing R1, R5. If WebKit turns out to route ⌘V through the Edit menu's `paste:` action instead, the same subclass overrides `paste(_:)` with the same logic.
- KTD2. **Decide "paste locally or type" with one page query.** After consuming ⌘V, the view asks its page (main frame) whether `document.activeElement` is an `input`, `textarea` or content-editable element. Editable means a normal local paste into the page (R4), even while a run is active; anything else, an error, or no answer means typing, or is ignored if a run is already active (R10). Implements R4, R10.
- KTD3. **Synthesize key events in-process, never system-wide.** Keystrokes are `NSEvent` key-down/key-up pairs with the US-layout key code, characters and modifier flags, delivered by calling `keyDown(with:)`, `keyUp(with:)` and `flagsChanged(with:)` on the `PaneWebView` captured when the run starts, so the run stays on that pane even if focus moves. Shift is sent as its own `flagsChanged` down and up around shifted keys, so a console that tracks modifier state sees a real Shift press. In-process delivery needs no Accessibility permission and cannot leak into other apps. Implements R1, R5, R6.
- KTD4. **Pure key map, separate from delivery.** A `KeyMap` turns text into an ordered list of keystrokes (key code plus shift) and a skipped count: CRLF and CR collapse to one line break, line break becomes Return (key code 36) with Shift, Tab is key code 48, R7's punctuation is normalized first, and anything else without a US key is skipped. Implements R6, R7, R8 and inherits the Key Decision governing R6. It has no AppKit dependency so tests compile it directly.
- KTD5. **One app-wide `Typist` runs at a fixed pace.** It owns at most one run (a second ⌘V while running is consumed and ignored, R10), sends keystrokes from a Task with a fixed delay between key events (start at 10 ms after key-down and 10 ms after key-up, about 50 characters a second, one constant), and cancels between keystrokes. Before the first keystroke it waits until no Command, Option, Control or Shift key is physically held (the ⌘ from the triggering ⌘V otherwise reaches the remote as a held Cmd/Win), cancelling with "Release ⌘ to type" after a short timeout. Implements R5, R9, R10. Pace is tuned against a real Comet during verification; only the constant changes.
- KTD6. **Esc cancels through a local event monitor; status shows on the tile.** While a run is active, a local key-down monitor swallows Esc (key code 53) and cancels the run, so the expand view's `.onExitCommand` does not also fire. The tile shows a banner in the `loginFailed` style: "Typing 120 of 2,000. Esc to stop", then "Typed. 1 character skipped." (or "Stopped.") for a few seconds. Implements R8, R9.
- KTD7. **Toggle is a `UserDefaults` bool read at ⌘V time.** Key `typeClipboardOnPaste`, registered default `true`, bound with `@AppStorage` to a checkmark menu item "Type Clipboard on ⌘V" in the existing Layout menu. `PaneWebView` reads it from `UserDefaults` on each ⌘V, so no plumbing is needed. Implements R2, R3 and inherits the Key Decision governing R2, R3.
- KTD8. **Host-less unit-test target.** XcodeGen gains a `CometWallTests` bundle that compiles `KeyMap.swift` and the `Typist` sequencing core directly instead of injecting into the hardened-runtime, ad-hoc-signed app. `CometWall.xcodeproj` is committed, so it is regenerated and committed with the change.

### High-Level Technical Design

Directional only; names may change in implementation.

```mermaid
flowchart TB
  K[⌘V in a pane] --> T{Toggle on?}
  T -->|no| S[super: today's behavior]
  T -->|yes| E{Page focus editable?}
  E -->|yes| P[Local paste into page]
  E -->|no or unknown| R{Typist already running?}
  R -->|yes| I[Consume, ignore]
  R -->|no| M[KeyMap: clipboard text to keystrokes + skipped count]
  M --> Y[Typist sends paced key events to pane window]
```

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Typing: run starts
  Typing --> Finished: last key sent
  Typing --> Stopped: Esc
  Finished --> Idle: banner times out
  Stopped --> Idle: banner times out
```

### Assumptions

- The Comet console reads key events from the web view's DOM like any other key press, so synthesized `NSEvent`s reach the remote the same way typed ones do. AE1 on a real Comet proves this; if it fails, execution stops and reports rather than switching to the Toolbox path (excluded by the governing Key Decision).
- The pane that received ⌘V is the key window's first responder when typing starts; typing targets that pane's view for the whole run even if focus moves.

### Risks

| Risk | Mitigation |
|---|---|
| Comet drops keys at 50 chars/s | Pace is one constant; tune on AE5's 2,000-character run before shipping |
| Console ignores a Shift carried only in modifier flags | KTD3 sends explicit `flagsChanged` Shift events |
| Esc also collapses the expanded pane | KTD6 monitor swallows Esc while a run is active |
| Test bundle cannot load into the signed app | KTD8 host-less target compiles the sources directly |

---

## Implementation Units

### U1. Key map and test target

- **Goal:** Pure text-to-keystroke conversion with a skipped count, under test.
- **Requirements:** R6, R7, R8 (KTD4, KTD8).
- **Dependencies:** None.
- **Files:** `CometWall/Typing/KeyMap.swift` (new), `CometWallTests/KeyMapTests.swift` (new), `project.yml`, `CometWall.xcodeproj/project.pbxproj` (regenerated), `CometWall.xcodeproj/xcshareddata/xcschemes/CometWall.xcscheme` (new, generated).
- **Approach:** Table of US-layout key codes for printable ASCII with a shift flag per character; normalization pass for R7 before lookup; returns keystrokes plus skipped count. Add `CometWallTests` (`bundle.unit-test`, no host) to `project.yml`, declare `scheme: { testTargets: [CometWallTests] }` under `targets.CometWall` so a shared scheme is generated, then run `xcodegen generate`.
- **Execution note:** Test-first; the mapping is the easiest part to get subtly wrong.
- **Test scenarios:**
  - `abc` gives three unshifted keys; `A!` gives two shifted keys with the right codes.
  - `line1\nline2`, `\r\n` and `\r` each give exactly one Shift+Return between the lines.
  - `“Ship it” — now 🚀` maps to the keystrokes of `"Ship it" - now ` with skipped count 1 (AE4).
  - `’`, `‘`, `–`, `…` become `'`, `'`, `-`, `...`.
  - `café` skips `é` (count 1); a tab maps to key code 48; empty text gives no keystrokes and count 0.
- **Verification:** `xcodebuild test` passes the KeyMap tests.

### U2. Typist engine

- **Goal:** Paced, cancellable, single-run delivery of keystrokes.
- **Requirements:** R5, R9, R10 (KTD3, KTD5).
- **Dependencies:** U1.
- **Files:** `CometWall/Typing/Typist.swift` (new), `CometWallTests/TypistTests.swift` (new).
- **Approach:** `@MainActor` observable object with an injectable key sink and delay so tests run with zero pace. Publishes progress (sent, total, skipped, state). The production sink builds key-down, key-up and Shift `flagsChanged` `NSEvent`s and calls the matching handler on the captured `PaneWebView` (KTD3). The held-modifier check takes an injectable modifier-state source.
- **Test scenarios:**
  - A fake sink receives every keystroke in order, with Shift down/up around shifted keys.
  - `start` while a run is active returns false and the sink sees no interleaved keys (R10).
  - `cancel` mid-run stops further keys and ends in the stopped state with the count sent so far (R9, AE5).
  - Finishing a run reports the skipped count from the key map.
  - While the injected modifier state reports Command held, the sink sees no keys; after release, typing starts; if it stays held past the timeout, the run ends stopped.
- **Verification:** `xcodebuild test` passes the Typist tests.

### U3. ⌘V interception, editable check and menu toggle

- **Goal:** ⌘V in a pane types the clipboard when the toggle is on and the page focus is not editable.
- **Requirements:** R1, R2, R3, R4, R10 (KTD1, KTD2, KTD7).
- **Dependencies:** U2.
- **Files:** `CometWall/PaneWebView.swift` (new), `CometWall/Panes.swift`, `CometWall/CometWallApp.swift`.
- **Approach:** `PaneStore.webView(for:)` creates `PaneWebView` instead of `WKWebView` and gives it the pane name and the shared `Typist`. Override per KTD1; read `NSPasteboard.general` plain string; empty or non-text clipboard does nothing. Register the default and add the checkmark menu item to the Layout menu.
- **Test expectation:** none for unit tests; the AppKit and page wiring is checked by AE1 to AE3 on a real Comet. The decision logic lives in U1 and U2.
- **Verification:** App builds; AE1, AE2, AE3 pass manually.

### U4. Esc cancel and tile status banner

- **Goal:** Tim can see and stop typing.
- **Requirements:** R8, R9 (KTD6).
- **Dependencies:** U3.
- **Files:** `CometWall/CometWallApp.swift`, `CometWall/Panes.swift` or `CometWall/Typing/Typist.swift`.
- **Approach:** Install the local Esc monitor when a run starts and remove it when it ends. `Tile` shows the banner for the pane whose name matches the active or just-finished run, styled like the `loginFailed` banner, cleared after about four seconds.
- **Test expectation:** none for unit tests; cancel semantics are covered in U2, the banner and Esc routing by AE4 and AE5 manually.
- **Verification:** AE4 and AE5 pass manually; Esc with no run active still collapses an expanded pane.

---

## Verification Contract

| Gate | Command or check | Proves |
|---|---|---|
| Project generates | `xcodegen generate` leaves `CometWall.xcodeproj` matching the commit | KTD8 |
| Unit tests | `xcodebuild -project CometWall.xcodeproj -scheme CometWall -destination 'platform=macOS' test` | U1, U2 |
| App builds | `xcodebuild -project CometWall.xcodeproj -scheme CometWall -configuration Debug build` | U3, U4 compile |
| Real Comet | Tim runs AE1 to AE5 against a live Comet pane with Wispr Flow | R1 to R10 end to end; tune KTD5 pace if keys drop |

No Comet or Wispr Flow is reachable from the build machine, so the last gate is Tim's and is listed in the PR as a manual check.

---

## Definition of Done

- U1 to U4 are implemented and the unit tests pass with the command above.
- The Debug build succeeds and the regenerated project file and shared scheme are committed with the sources.
- Esc collapses an expanded pane as before when no run is active.
- No dead code from abandoned approaches remains in the diff.
- The PR lists AE1 to AE5 as the manual checks for Tim, with the pace constant named.
