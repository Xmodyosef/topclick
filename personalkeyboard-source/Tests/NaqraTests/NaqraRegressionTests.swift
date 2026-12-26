import XCTest
import UIKit
import CoreText
// Hostless: sources under test compile into this bundle (see project.yml);
// importing the app module fails with "Unable to find module dependency".

final class ClipboardHistoryCodecTests: XCTestCase {
    func testJSONRoundTripPreservesUnicodeAndLegacySeparatorCharacters() throws {
        let original = ["before\u{1F}inside", "مرحبا 👋", "English"]
        let encoded = try XCTUnwrap(ClipboardHistoryCodec.encode(original))
        XCTAssertEqual(ClipboardHistoryCodec.decode(encoded), original)
    }

    func testLegacyFormatMigrationKeepsOriginalItemOrder() {
        XCTAssertEqual(
            ClipboardHistoryCodec.decodeLegacy("first\u{1F}second\u{1F}third"),
            ["first", "second", "third"]
        )
    }

    func testMalformedAndOversizedDocumentsAreRejected() {
        XCTAssertNil(ClipboardHistoryCodec.decode("{not-json"))
        XCTAssertNil(ClipboardHistoryCodec.encode([String(repeating: "x", count: 5_001)]))
        XCTAssertNil(ClipboardHistoryCodec.encode(Array(repeating: "x", count: 21)))
    }
}

final class LatestSelectionGateTests: XCTestCase {
    func testLateRequestAIsRejectedAfterRequestBStarts() async throws {
        let gate = LatestSelectionGate()
        let maybeRequestA = await gate.begin()
        let requestA = try XCTUnwrap(maybeRequestA)

        let lateA = Task {
            try? await Task.sleep(nanoseconds: 80_000_000)
            return await gate.isCurrent(requestA)
        }

        let maybeRequestB = await gate.begin()
        let requestB = try XCTUnwrap(maybeRequestB)
        let bIsCurrent = await gate.isCurrent(requestB)
        let aIsStillCurrent = await lateA.value

        XCTAssertTrue(bIsCurrent)
        XCTAssertFalse(aIsStillCurrent)
    }
}


final class SymbolPageCountTests: XCTestCase {
    func testArabicSymbolsContainExactlyTwoPages() {
        XCTAssertEqual(KeyboardSymbolCatalog.builtinArabicSymbols.count, 2)
    }

    func testEnglishSymbolsContainExactlyTwoPages() {
        XCTAssertEqual(KeyboardSymbolCatalog.builtinEnglishSymbols.count, 2)
    }
}


final class KeyboardGlyphMetricsTests: XCTestCase {
    func testArabicAndUnicodeSymbolsUseReducedGlyphScale() {
        XCTAssertTrue(KeyboardGlyphMetrics.usesSymbolScale("﷼"))
        XCTAssertTrue(KeyboardGlyphMetrics.usesSymbolScale("٪"))
        XCTAssertTrue(KeyboardGlyphMetrics.usesSymbolScale("∞"))
        XCTAssertTrue(KeyboardGlyphMetrics.usesSymbolScale("؟"))
    }

    func testDigitsAndLettersKeepTheLetterGlyphScale() {
        XCTAssertFalse(KeyboardGlyphMetrics.usesSymbolScale("1"))
        XCTAssertFalse(KeyboardGlyphMetrics.usesSymbolScale("a"))
        XCTAssertFalse(KeyboardGlyphMetrics.usesSymbolScale("م"))
    }

    func testSymbolOpticalSizingMatchesLetterQuality() {
        // Default symbols match the 26pt letter standard; tiny low
        // punctuation is enlarged and raised, quotes lowered to center.
        XCTAssertEqual(KeyboardGlyphMetrics.pointSize(for: "؟"), KeyboardGlyphMetrics.letterPointSize)
        XCTAssertGreaterThan(KeyboardGlyphMetrics.pointSize(for: "."), KeyboardGlyphMetrics.letterPointSize)
        XCTAssertGreaterThan(KeyboardGlyphMetrics.pointSize(for: "،"), KeyboardGlyphMetrics.letterPointSize)
        XCTAssertGreaterThan(KeyboardGlyphMetrics.baselineOffset(for: "."), 0)
        XCTAssertGreaterThan(KeyboardGlyphMetrics.baselineOffset(for: "_"), 0)
        XCTAssertLessThan(KeyboardGlyphMetrics.baselineOffset(for: "\""), 0)
        XCTAssertLessThan(KeyboardGlyphMetrics.baselineOffset(for: "'"), 0)
        XCTAssertEqual(KeyboardGlyphMetrics.baselineOffset(for: "؟"), 0)
    }

    func testSymbolPagesHaveNoDuplicatesAndNoGridPeriod() {
        for pages in [KeyboardSymbolCatalog.builtinArabicSymbols,
                      KeyboardSymbolCatalog.builtinEnglishSymbols] {
            let flat = pages.flatMap { $0 }.flatMap { $0 }
            XCTAssertEqual(flat.count, Set(flat).count, "duplicate glyph in symbol pages")
            XCTAssertFalse(flat.contains("."), "period lives on the bottom key only")
            XCTAssertEqual(flat.filter { $0 == "#" }.count, 1)
            XCTAssertEqual(flat.filter { $0 == "_" }.count, 1)
        }
        // Riyal sits on the wide last row of Arabic page 1, never cramped.
        XCTAssertTrue(KeyboardSymbolCatalog.builtinArabicSymbols[0][3].contains("﷼"))
    }
}

final class SoundPackCatalogTests: XCTestCase {
    func testPianoAndDedicatedTypewriterPacksAreSelectable() {
        XCTAssertTrue(SoundPackStore.knownIDs.contains("piano"))
        XCTAssertTrue(SoundPackStore.knownIDs.contains("typewriter"))
        XCTAssertEqual(SoundPackStore.title(for: "piano"), "همس")
    }
}


final class KeyboardTypographyTests: XCTestCase {
    /// Samples cover letters, hamza/taa, composed tashkeel, and Arabic question mark.
    /// Isolated combining marks alone are not asserted — they need a base letter.
    private let arabicKeySamples = ["ا", "ب", "م", "ي", "ع", "ة", "بَ", "بّ", "؟"]

    func testArabicKeyGlyphsResolveThroughAppleSystemFontCascade() {
        for sample in arabicKeySamples {
            let font = KeyboardTypography.font(for: sample, size: 26, weight: .medium)
            XCTAssertEqual(font.pointSize, 26, "Unexpected point size for \(sample)")
            XCTAssertTrue(KeyboardTypography.containsArabicScript(sample))

            // Assert what UIKit actually draws: CTLine glyph count after cascade.
            // Do not require familyName to contain "Arabic" (.AppleSystemUIFont is OK).
            // Do not rely only on CTFontGetGlyphsForCharacters on isolated marks.
            let attrs: [NSAttributedString.Key: Any] = [.font: font]
            let line = CTLineCreateWithAttributedString(
                NSAttributedString(string: sample, attributes: attrs) as CFAttributedString
            )
            XCTAssertGreaterThan(
                CTLineGetGlyphCount(line),
                0,
                "System cascade produced no drawable glyphs for \(sample)"
            )
        }
    }

    func testLatinKeysRemainOnTheDefaultSystemFont() {
        XCTAssertFalse(KeyboardTypography.containsArabicScript("A"))
        XCTAssertFalse(KeyboardTypography.containsArabicScript("7"))
        let font = KeyboardTypography.font(for: "A", size: 26, weight: .medium)
        XCTAssertEqual(font.fontName, UIFont.systemFont(ofSize: 26, weight: .medium).fontName)
    }

    func testArabicUsesOfficialSystemUIFont() {
        let sample = "ا"
        let font = KeyboardTypography.font(for: sample, size: 26, weight: .medium)
        XCTAssertEqual(font.fontName, UIFont.systemFont(ofSize: 26, weight: .medium).fontName)
        XCTAssertEqual(font.pointSize, 26)
    }
}

final class KeyboardInputLogicTests: XCTestCase {
    func testLanguageToggleSwitchesBothWays() {
        XCTAssertEqual(KeyboardInputLogic.toggledLanguageCode(from: "ar"), "en")
        XCTAssertEqual(KeyboardInputLogic.toggledLanguageCode(from: "en"), "ar")
        // Unknown codes fall back to the Arabic-first default.
        XCTAssertEqual(KeyboardInputLogic.toggledLanguageCode(from: ""), "ar")
    }

    func testWordDeleteRemovesLastWordPlusSeparator() {
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: "hello world"), 6)
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: "مرحبا بالعالم"), 8)
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: "line one\nsecond"), 7)
    }

    func testWordDeleteNeverDropsBelowOneCharacter() {
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: ""), 1)
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: "a"), 2)
        // Trailing space: split drops it, so the swipe still takes the word.
        XCTAssertEqual(KeyboardInputLogic.wordDeleteCount(beforeInput: "hello "), 6)
    }

    func testDoubleSpaceSwitchInsideInterval() {
        let last = Date(timeIntervalSince1970: 1_000)
        XCTAssertTrue(KeyboardInputLogic.isDoubleSpaceSwitch(
            beforeInput: "word ", lastSpaceTap: last,
            now: last.addingTimeInterval(0.40), interval: 0.40))
    }

    func testDoubleSpaceSwitchRejectsSlowOrNonSpaceTaps() {
        let last = Date(timeIntervalSince1970: 1_000)
        XCTAssertFalse(KeyboardInputLogic.isDoubleSpaceSwitch(
            beforeInput: "word ", lastSpaceTap: last,
            now: last.addingTimeInterval(0.41), interval: 0.40))
        XCTAssertFalse(KeyboardInputLogic.isDoubleSpaceSwitch(
            beforeInput: "word", lastSpaceTap: last,
            now: last.addingTimeInterval(0.10), interval: 0.40))
        XCTAssertFalse(KeyboardInputLogic.isDoubleSpaceSwitch(
            beforeInput: "word ", lastSpaceTap: nil,
            now: last, interval: 0.40))
    }

    func testTrackpadStepFlipsForArabic() {
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: 8, isArabic: false), 1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: -8, isArabic: false), -1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: 8, isArabic: true), -1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: -8, isArabic: true), 1)
    }
}
