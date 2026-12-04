import Foundation

/// One key press on a US keyboard: the virtual key code, whether Shift is held,
/// the character it produces, and the character the same key gives unshifted.
struct KeyStroke: Equatable {
    let keyCode: UInt16
    let shift: Bool
    let characters: String
    let base: String
}

struct KeyPlan: Equatable {
    let strokes: [KeyStroke]
    /// Characters with no key on a US layout, left out of `strokes`.
    let skipped: Int
}

/// Turns clipboard text into the key presses that type it on a US-layout remote.
enum KeyMap {
    static func plan(for text: String) -> KeyPlan {
        var strokes: [KeyStroke] = []
        var skipped = 0
        // Unicode scalars, not Characters: Swift treats "\r\n" as one Character.
        var scalars = normalized(text).unicodeScalars.makeIterator()
        var pendingCR = false
        while let scalar = scalars.next() {
            if scalar == "\n" && pendingCR { pendingCR = false; continue }
            pendingCR = scalar == "\r"
            if scalar == "\n" || scalar == "\r" {
                strokes.append(lineBreak)
            } else if let stroke = keys[Character(scalar)] {
                strokes.append(stroke)
            } else {
                skipped += 1
            }
        }
        return KeyPlan(strokes: strokes, skipped: skipped)
    }

    /// Line breaks are Shift+Return: a new line in chat inputs, never a send.
    static let lineBreak = KeyStroke(keyCode: 36, shift: true, characters: "\r", base: "\r")

    private static let replacements: [Character: String] = [
        "\u{2018}": "'", "\u{2019}": "'", "\u{201A}": "'",
        "\u{201C}": "\"", "\u{201D}": "\"", "\u{201E}": "\"",
        "\u{2013}": "-", "\u{2014}": "-", "\u{2026}": "...",
        "\u{00A0}": " ",
    ]

    private static func normalized(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.utf8.count)
        for scalar in text.unicodeScalars {
            if let r = replacements[Character(scalar)] { out += r } else { out.unicodeScalars.append(scalar) }
        }
        return out
    }

    private static let keys: [Character: KeyStroke] = {
        // (unshifted, shifted, key code) for every key that types a character.
        let layout: [(Character, Character, UInt16)] = [
            ("a", "A", 0), ("s", "S", 1), ("d", "D", 2), ("f", "F", 3), ("h", "H", 4), ("g", "G", 5),
            ("z", "Z", 6), ("x", "X", 7), ("c", "C", 8), ("v", "V", 9), ("b", "B", 11), ("q", "Q", 12),
            ("w", "W", 13), ("e", "E", 14), ("r", "R", 15), ("y", "Y", 16), ("t", "T", 17),
            ("1", "!", 18), ("2", "@", 19), ("3", "#", 20), ("4", "$", 21), ("6", "^", 22), ("5", "%", 23),
            ("=", "+", 24), ("9", "(", 25), ("7", "&", 26), ("-", "_", 27), ("8", "*", 28), ("0", ")", 29),
            ("]", "}", 30), ("o", "O", 31), ("u", "U", 32), ("[", "{", 33), ("i", "I", 34), ("p", "P", 35),
            ("l", "L", 37), ("j", "J", 38), ("'", "\"", 39), ("k", "K", 40), (";", ":", 41), ("\\", "|", 42),
            (",", "<", 43), ("/", "?", 44), ("n", "N", 45), ("m", "M", 46), (".", ">", 47), ("`", "~", 50),
        ]
        var map: [Character: KeyStroke] = [
            " ": KeyStroke(keyCode: 49, shift: false, characters: " ", base: " "),
            "\t": KeyStroke(keyCode: 48, shift: false, characters: "\t", base: "\t"),
        ]
        for (plain, shifted, code) in layout {
            map[plain] = KeyStroke(keyCode: code, shift: false, characters: String(plain), base: String(plain))
            map[shifted] = KeyStroke(keyCode: code, shift: true, characters: String(shifted), base: String(plain))
        }
        return map
    }()
}
