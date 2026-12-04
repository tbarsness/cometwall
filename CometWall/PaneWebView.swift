import AppKit
import WebKit
import os

let typingLog = Logger(subsystem: "com.timbarsness.cometwall", category: "typing")

enum TypeClipboard {
    /// UserDefaults key for the "Type Clipboard on ⌘V" menu toggle.
    static let defaultsKey = "typeClipboardOnPaste"
    static var isOn: Bool { UserDefaults.standard.object(forKey: defaultsKey) as? Bool ?? true }

    /// True while ⌘, ⌥, ⌃ or ⇧ is physically held.
    static func modifiersHeld() -> Bool {
        !NSEvent.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
    }
}

/// A pane's web view. The Comet console forwards key presses to the remote as
/// USB keyboard input and never reads the browser clipboard, so a paste (including
/// Wispr Flow's dictation, which pastes with ⌘V) reaches the remote as a lone "v".
/// With the toggle on, ⌘V here types the clipboard into the remote instead.
final class PaneWebView: WKWebView {
    var paneName = ""
    weak var typist: Typist?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // Every pane stays mounted (hidden tiles are only transparent), so each one
        // is offered every key equivalent; act only for the pane that has focus.
        guard isPasteShortcut(event), TypeClipboard.isOn, let typist,
              let window, window.isKeyWindow,
              let responder = window.firstResponder as? NSView, responder.isDescendant(of: self)
        else { return super.performKeyEquivalent(with: event) }

        // Read the clipboard now: a dictation app may restore the old clipboard
        // while the page check below is still running.
        let text = NSPasteboard.general.string(forType: .string) ?? ""
        evaluateJavaScript(Self.focusProbe) { [weak self] result, error in
            guard let self else { return }
            let info = result as? [Any]
            let editable = info?.first as? Bool ?? false
            let focus = info?.last as? String ?? "unknown"
            typingLog.notice("⌘V pane=\(self.paneName, privacy: .public) focus=\(focus, privacy: .public) editable=\(editable) error=\(error.map { String(describing: $0) } ?? "none", privacy: .public)")
            if editable {
                // The page's own field (e.g. the KVM login box): paste locally.
                if !NSApp.sendAction(Selector(("paste:")), to: self, from: self) {
                    self.forwardKeyEquivalent(event)
                }
            } else {
                self.type(text, with: typist)
            }
        }
        return true
    }

    private func forwardKeyEquivalent(_ event: NSEvent) { _ = super.performKeyEquivalent(with: event) }

    private func isPasteShortcut(_ event: NSEvent) -> Bool {
        event.type == .keyDown
            && event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command
            && event.charactersIgnoringModifiers == "v"
    }

    private func type(_ text: String, with typist: Typist) {
        guard !text.isEmpty else { return }
        let plan = KeyMap.plan(for: text)
        if !typist.start(plan, pane: paneName, send: { [weak self] in self?.deliver($0) }) {
            typingLog.notice("⌘V ignored: already typing")
        }
    }

    /// Hands a synthesized key event straight to this view, so the run stays on
    /// this pane even if focus moves, and nothing leaves the app.
    private func deliver(_ event: KeyEvent) {
        guard let window else { return }
        func make(_ type: NSEvent.EventType, shift: Bool, chars: String, base: String, code: UInt16) -> NSEvent? {
            NSEvent.keyEvent(with: type, location: .zero, modifierFlags: shift ? .shift : [],
                             timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                             context: nil, characters: chars, charactersIgnoringModifiers: base,
                             isARepeat: false, keyCode: code)
        }
        let leftShift: UInt16 = 56
        switch event {
        case .shiftDown:
            make(.flagsChanged, shift: true, chars: "", base: "", code: leftShift).map(flagsChanged(with:))
        case .shiftUp:
            make(.flagsChanged, shift: false, chars: "", base: "", code: leftShift).map(flagsChanged(with:))
        case .keyDown(let s):
            make(.keyDown, shift: s.shift, chars: s.characters, base: s.base, code: s.keyCode).map(keyDown(with:))
        case .keyUp(let s):
            make(.keyUp, shift: s.shift, chars: s.characters, base: s.base, code: s.keyCode).map(keyUp(with:))
        }
    }

    /// Returns [isEditable, description] for the page's focused element. The
    /// description is logged so a console that keeps focus in a hidden input
    /// (which would read as editable) can be spotted.
    private static let focusProbe = """
    (() => {
      const e = document.activeElement;
      if (!e) return [false, "none"];
      const nonText = ["button","checkbox","radio","submit","reset","file","image","range","color","hidden"];
      const editable = e.isContentEditable || e.tagName === "TEXTAREA"
        || (e.tagName === "INPUT" && !nonText.includes((e.type || "").toLowerCase()));
      const hidden = e.offsetWidth === 0 && e.offsetHeight === 0;
      return [editable, e.tagName + (e.type ? "[" + e.type + "]" : "") + (e.id ? "#" + e.id : "") + (hidden ? " (hidden)" : "")];
    })()
    """
}
