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

    /// Double-space language switch: the previous tap already inserted a
    /// space, and this tap lands inside the switch interval.
    static func isDoubleSpaceSwitch(beforeInput before: String,
                                    lastSpaceTap: Date?,
                                    now: Date,
                                    interval: TimeInterval) -> Bool {
        guard before.hasSuffix(" "), let lastSpaceTap else { return false }
        return now.timeIntervalSince(lastSpaceTap) <= interval
    }

    /// Caret step for one space-bar trackpad tick. Arabic/RTL flips the
    /// visual drag direction against the logical caret offset.
    static func trackpadStep(delta: CGFloat, isArabic: Bool) -> Int {
        let writingDirectionSign = isArabic ? -1 : 1
        return (delta > 0 ? 1 : -1) * writingDirectionSign
    }
}
