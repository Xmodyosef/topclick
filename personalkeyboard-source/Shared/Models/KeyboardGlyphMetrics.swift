import Foundation

/// Optical sizing for symbol keys (owner note 2026-12-16: the symbols page
/// must match the letters page quality).
///
/// Letters render at 26pt. A single 24pt size for every symbol left low
/// punctuation (`.` `,` `،`) lost at the bottom of its key and quotes
/// stranded at the top, because those glyphs occupy a tiny slice of the
/// font's em box. Each category therefore gets its own point size and a
/// baseline offset that optically centers the glyph in the key.
enum KeyboardGlyphMetrics {
    /// Letter-key point size; the quality standard symbols are matched to.
    static let letterPointSize: CGFloat = 26

    static func usesSymbolScale(_ text: String) -> Bool {
        text.unicodeScalars.contains {
            CharacterSet.symbols.contains($0) || CharacterSet.punctuationCharacters.contains($0)
        }
    }

    /// Point size for one symbol key, by glyph category.
    static func pointSize(for text: String) -> CGFloat {
        switch text {
        case ".", ",", "،", "·":
            return 34 // tiny low dot: needs the most enlargement
        case "_":
            return 32
        case "…":
            return 28
        case "\"", "'", "`":
            return 30 // quotes are small and sit high
        case "-", "+", "=", "×", "÷", "≈", "≠", "±", "<", ">", "~", "^", "°", "•", "*":
            return 28 // mid-height operators read smaller than letters
        case "(", ")", "[", "]", "{", "}", "«", "»", "/", "\\", "|":
            return 27 // tall brackets already fill the key
        case "﷼":
            return 23 // wide ligature on a wide last-row key; no shrink-to-fit crush
        case "$", "€", "£", "¥", "٪", "%":
            return 25
        case "©", "®", "™":
            return 22
        default:
            return letterPointSize
        }
    }

    /// Baseline shift (points, positive raises the glyph) that optically
    /// centers categories whose ink sits at the font's baseline or cap line.
    static func baselineOffset(for text: String) -> CGFloat {
        switch text {
        case ".", ",", "،", "·":
            return 7
        case "_":
            return 8
        case "…":
            return 5
        case "\"", "'", "`":
            return -6
        case "^", "°", "*":
            return -4
        default:
            return 0
        }
    }
}
