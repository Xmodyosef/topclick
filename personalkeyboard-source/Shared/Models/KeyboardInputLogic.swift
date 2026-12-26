import Foundation

/// Pure input decisions shared by the keyboard extension and the hostless
/// tests. The view controller owns the side effects (proxy, timers, UI);
/// these functions only decide, so input/delete/switch behaviour can be
/// tested without a device.
enum KeyboardInputLogic {
    /// Language code after one toggle. Unknown codes fall back to Arabic,
    /// matching the keyboard's Arabic-first default.
    static func toggledLanguageCode(from code: String) -> String {
        code == "ar" ? "en" : "ar"
    }

    /// Characters a word-delete swipe removes: the last word before the
    /// caret plus one separator, at least one character.
    static func wordDeleteCount(beforeInput before: String) -> Int {
        let token = String(before.split { $0 == " " || $0 == "\n" }.last ?? "")
        return max(token.count + 1, 1)
    }

    /// Gboard-style space-bar language swipe: a clear, quick horizontal
    /// flick. The 48pt distance plus 0.35s window keep fast typing and the
    /// slow trackpad caret drag from switching by accident.
    static func isLanguageSwipe(dx: CGFloat, elapsed: TimeInterval) -> Bool {
        abs(dx) >= 48 && elapsed <= 0.35
    }

    /// Caret step for one space-bar trackpad tick. Arabic/RTL flips the
    /// visual drag direction against the logical caret offset.
    static func trackpadStep(delta: CGFloat, isArabic: Bool) -> Int {
        let writingDirectionSign = isArabic ? -1 : 1
        return (delta > 0 ? 1 : -1) * writingDirectionSign
    }

    /// Phase-1 validation for the in-place language retitle: every row of
    /// the incoming layout must fit the tracked button capacity, with no
    /// empty row, before any title or hidden flag is touched. A false
    /// result means zero mutation and the caller remounts the middle.
    static func surfaceRetitleIsSafe(rowCapacities: [Int], rows: [[String]],
                                     numberRowCapacity: Int, numberRowTitles: [String]) -> Bool {
        guard !rows.isEmpty, rowCapacities.count == rows.count else { return false }
        for (capacity, titles) in zip(rowCapacities, rows) {
            guard capacity >= titles.count, !titles.isEmpty else { return false }
        }
        if !numberRowTitles.isEmpty {
            guard numberRowCapacity >= numberRowTitles.count else { return false }
        }
        return true
    }
}
