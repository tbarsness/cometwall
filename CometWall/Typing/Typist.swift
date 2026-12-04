import Foundation

/// A single key event the typist asks its sink to deliver.
enum KeyEvent: Equatable {
    case shiftDown, shiftUp
    case keyDown(KeyStroke), keyUp(KeyStroke)
}

/// Types a `KeyPlan` one key at a time at a steady pace. At most one run is
/// active app-wide, so two pastes can never interleave on the remote.
@MainActor
final class Typist: ObservableObject {
    enum State: Equatable {
        case typing
        case finished
        /// Esc pressed mid-run.
        case stopped
        /// A modifier from the triggering ⌘V stayed held, so nothing was typed.
        case modifierHeld
    }

    struct Progress: Equatable {
        let pane: String
        var sent: Int
        let total: Int
        let skipped: Int
        var state: State
    }

    /// The current or most recent run; cleared a few seconds after it ends.
    @Published private(set) var progress: Progress?
    private(set) var task: Task<Void, Never>?
    var isRunning: Bool { progress?.state == .typing }

    private let delay: Duration
    private let pollInterval: Duration
    private let modifierTimeout: Duration
    private let modifiersHeld: () -> Bool
    private let clearAfter: Duration

    /// `delay` follows every key event. The Comet relays keys over the network,
    /// so typing faster than it forwards them drops characters.
    init(delay: Duration = .milliseconds(10),
         pollInterval: Duration = .milliseconds(10),
         modifierTimeout: Duration = .seconds(2),
         clearAfter: Duration = .seconds(4),
         modifiersHeld: @escaping () -> Bool) {
        self.delay = delay
        self.pollInterval = pollInterval
        self.modifierTimeout = modifierTimeout
        self.clearAfter = clearAfter
        self.modifiersHeld = modifiersHeld
    }

    /// Starts typing `plan` through `send`. Returns false, sending nothing, while
    /// another run is active.
    @discardableResult
    func start(_ plan: KeyPlan, pane: String, send: @escaping (KeyEvent) -> Void) -> Bool {
        guard !isRunning else { return false }
        progress = Progress(pane: pane, sent: 0, total: plan.strokes.count, skipped: plan.skipped, state: .typing)
        task = Task { [weak self] in
            guard let self else { return }
            // The ⌘ (or Shift) of the paste shortcut is often still down; typing
            // now would reach the remote as Cmd/Win shortcuts.
            guard await self.waitForModifierRelease() else {
                return self.end(Task.isCancelled ? .stopped : .modifierHeld)
            }
            for stroke in plan.strokes {
                if Task.isCancelled { return self.end(.stopped) }
                // A started stroke always completes, so no key is left down remotely.
                if stroke.shift { await self.emit(.shiftDown, send) }
                await self.emit(.keyDown(stroke), send)
                await self.emit(.keyUp(stroke), send)
                if stroke.shift { await self.emit(.shiftUp, send) }
                self.progress?.sent += 1
            }
            self.end(Task.isCancelled ? .stopped : .finished)
        }
        return true
    }

    func cancel() { task?.cancel() }

    private func emit(_ event: KeyEvent, _ send: (KeyEvent) -> Void) async {
        send(event)
        if delay > .zero { try? await Task.sleep(for: delay) } else { await Task.yield() }
    }

    private func waitForModifierRelease() async -> Bool {
        let deadline = ContinuousClock.now + modifierTimeout
        while modifiersHeld() {
            if Task.isCancelled || ContinuousClock.now >= deadline { return false }
            try? await Task.sleep(for: pollInterval)
        }
        return true
    }

    private func end(_ state: State) {
        progress?.state = state
        let ended = progress
        Task { [weak self, clearAfter] in
            try? await Task.sleep(for: clearAfter)
            if let self, self.progress == ended { self.progress = nil }
        }
    }
}
