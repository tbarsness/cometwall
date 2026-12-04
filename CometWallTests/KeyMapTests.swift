import XCTest

final class KeyMapTests: XCTestCase {
    private func typed(_ plan: KeyPlan) -> String { plan.strokes.map(\.characters).joined() }

    func testLowercaseLettersAreUnshifted() {
        let plan = KeyMap.plan(for: "abc")
        XCTAssertEqual(plan.strokes.map(\.keyCode), [0, 11, 8])
        XCTAssertEqual(plan.strokes.map(\.shift), [false, false, false])
        XCTAssertEqual(plan.skipped, 0)
    }

    func testShiftedCharactersUseTheirBaseKey() {
        let plan = KeyMap.plan(for: "A!")
        XCTAssertEqual(plan.strokes, [
            KeyStroke(keyCode: 0, shift: true, characters: "A", base: "a"),
            KeyStroke(keyCode: 18, shift: true, characters: "!", base: "1"),
        ])
    }

    func testEveryLineBreakStyleBecomesOneShiftReturn() {
        for text in ["a\nb", "a\r\nb", "a\rb"] {
            let plan = KeyMap.plan(for: text)
            XCTAssertEqual(plan.strokes.count, 3, text.debugDescription)
            XCTAssertEqual(plan.strokes[1], KeyStroke(keyCode: 36, shift: true, characters: "\r", base: "\r"))
        }
    }

    func testTypographicPunctuationIsNormalizedAndEmojiSkipped() {
        let plan = KeyMap.plan(for: "\u{201C}Ship it\u{201D} \u{2014} now \u{1F680}")
        XCTAssertEqual(typed(plan), "\"Ship it\" - now ")
        XCTAssertEqual(plan.skipped, 1)
    }

    func testSingleQuotesDashesAndEllipsis() {
        XCTAssertEqual(typed(KeyMap.plan(for: "\u{2019}\u{2018}\u{2013}\u{2026}")), "''-...")
    }

    func testAccentedLetterIsSkippedAndTabIsTyped() {
        let plan = KeyMap.plan(for: "caf\u{E9}\t")
        XCTAssertEqual(typed(plan), "caf\t")
        XCTAssertEqual(plan.strokes.last?.keyCode, 48)
        XCTAssertEqual(plan.skipped, 1)
    }

    func testEmptyText() {
        XCTAssertEqual(KeyMap.plan(for: ""), KeyPlan(strokes: [], skipped: 0))
    }

    func testEveryPrintableASCIIIsTypeable() {
        let ascii = String((32...126).map { Character(UnicodeScalar($0)!) })
        let plan = KeyMap.plan(for: ascii)
        XCTAssertEqual(plan.skipped, 0)
        XCTAssertEqual(typed(plan), ascii)
    }
}
