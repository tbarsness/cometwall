import XCTest

@MainActor
final class TypistTests: XCTestCase {
    private func makeTypist(held: @escaping () -> Bool = { false }, timeout: Duration = .seconds(1)) -> Typist {
        Typist(delay: .zero, pollInterval: .milliseconds(1), modifierTimeout: timeout, modifiersHeld: held)
    }

    func testSendsEveryKeyInOrderWithShiftAroundShiftedKeys() async {
        let typist = makeTypist()
        var events: [KeyEvent] = []
        XCTAssertTrue(typist.start(KeyMap.plan(for: "aB"), pane: "P") { events.append($0) })
        await typist.task?.value
        let a = KeyMap.plan(for: "a").strokes[0], b = KeyMap.plan(for: "B").strokes[0]
        XCTAssertEqual(events, [.keyDown(a), .keyUp(a), .shiftDown, .keyDown(b), .keyUp(b), .shiftUp])
        XCTAssertEqual(typist.progress?.state, .finished)
        XCTAssertEqual(typist.progress?.sent, 2)
    }

    func testSecondStartWhileRunningIsRefused() async {
        let typist = makeTypist()
        var events: [KeyEvent] = []
        XCTAssertTrue(typist.start(KeyMap.plan(for: "abc"), pane: "P") { events.append($0) })
        XCTAssertFalse(typist.start(KeyMap.plan(for: "xyz"), pane: "Q") { events.append($0) })
        await typist.task?.value
        XCTAssertEqual(events.compactMap { if case .keyDown(let s) = $0 { s.characters } else { nil } }, ["a", "b", "c"])
        XCTAssertEqual(typist.progress?.pane, "P")
    }

    func testCancelStopsFurtherKeys() async {
        let typist = makeTypist()
        var downs = 0
        typist.start(KeyMap.plan(for: String(repeating: "a", count: 100)), pane: "P") { event in
            if case .keyDown = event { downs += 1; if downs == 3 { typist.cancel() } }
        }
        await typist.task?.value
        XCTAssertEqual(downs, 3)
        XCTAssertEqual(typist.progress?.state, .stopped)
        XCTAssertFalse(typist.isRunning)
    }

    func testFinishedRunReportsSkippedCount() async {
        let typist = makeTypist()
        typist.start(KeyMap.plan(for: "hi \u{1F680}"), pane: "P") { _ in }
        await typist.task?.value
        XCTAssertEqual(typist.progress?.skipped, 1)
        XCTAssertEqual(typist.progress?.state, .finished)
    }

    func testWaitsForHeldModifiersBeforeTyping() async {
        var polls = 0
        var keysWhileHeld = 0
        let typist = makeTypist(held: { polls += 1; return polls < 5 })
        typist.start(KeyMap.plan(for: "a"), pane: "P") { _ in if polls < 5 { keysWhileHeld += 1 } }
        await typist.task?.value
        XCTAssertEqual(keysWhileHeld, 0)
        XCTAssertEqual(typist.progress?.state, .finished)
    }

    func testModifierHeldPastTimeoutStopsWithoutTyping() async {
        let typist = makeTypist(held: { true }, timeout: .milliseconds(20))
        var events: [KeyEvent] = []
        typist.start(KeyMap.plan(for: "a"), pane: "P") { events.append($0) }
        await typist.task?.value
        XCTAssertEqual(events, [])
        XCTAssertEqual(typist.progress?.state, .modifierHeld)
    }
}
