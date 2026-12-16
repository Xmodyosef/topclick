import Foundation

/// Shared built-in symbol pages used by the keyboard extension and regression tests.
///
/// Owner note 2026-12-16 («خانة الرموز ليست بنفس جودة اللوحه»): pages are
/// grouped (punctuation / operators / brackets+currency, then code / math /
/// marks / signs), no glyph repeats across the two pages, and the period
/// lives only on the always-visible bottom key — not duplicated in the grid.
/// The wide last row carries brackets + currency so «﷼» is never cramped.
enum KeyboardSymbolCatalog {
    /// Arabic: two pages, with the last row reserved for action + delete.
    static let builtinArabicSymbols: [[[String]]] = [
        [
            ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
            ["؟", "!", "،", "؛", ":", "\"", "'", "«", "»", "…"],
            ["-", "+", "=", "٪", "*", "/", "&", "@", "#", "`"],
            ["(", ")", "﷼", "$", "€", "£"]
        ],
        [
            ["[", "]", "{", "}", "<", ">", "\\", "|", "~", "^"],
            ["•", "°", "×", "÷", "∞", "≈", "≠", "±", "µ", "¥"],
            ["§", "¶", "†", "‡", "‰", "◊", "©", "®", "™", "✓"],
            ["✗", "★", "☆", "♥", "♡", "_"]
        ]
    ]

    /// English: same two-page packing and grouping.
    static let builtinEnglishSymbols: [[[String]]] = [
        [
            ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
            ["?", "!", ",", ";", ":", "\"", "'", "«", "»", "…"],
            ["-", "+", "=", "%", "*", "/", "&", "@", "#", "`"],
            ["(", ")", "$", "€", "£", "¥"]
        ],
        [
            ["[", "]", "{", "}", "<", ">", "\\", "|", "~", "^"],
            ["•", "°", "×", "÷", "∞", "≈", "≠", "±", "µ", "♫"],
            ["§", "¶", "†", "‡", "‰", "◊", "©", "®", "™", "✓"],
            ["✗", "★", "☆", "♥", "♡", "_"]
        ]
    ]
}
