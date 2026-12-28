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

    func testLanguageSwipeNeedsClearQuickFlick() {
        XCTAssertTrue(KeyboardInputLogic.isLanguageSwipe(dx: 48, elapsed: 0.35))
        XCTAssertTrue(KeyboardInputLogic.isLanguageSwipe(dx: -60, elapsed: 0.20))
        // Short drags are trackpad/typing, slow drags are caret movement.
        XCTAssertFalse(KeyboardInputLogic.isLanguageSwipe(dx: 47, elapsed: 0.20))
        XCTAssertFalse(KeyboardInputLogic.isLanguageSwipe(dx: 80, elapsed: 0.36))
        XCTAssertFalse(KeyboardInputLogic.isLanguageSwipe(dx: 0, elapsed: 0.10))
    }

    func testSurfaceRetitleValidationIsAllOrNothing() {
        // Stable grid capacity 11/11/9 fits Arabic 11/11/9 and English 10/9/7.
        let caps = [11, 11, 9]
        let arabic = [Array(repeating: "ض", count: 11), Array(repeating: "ش", count: 11), Array(repeating: "ء", count: 9)]
        let english = [Array(repeating: "q", count: 10), Array(repeating: "a", count: 9), Array(repeating: "z", count: 7)]
        let digits = Array(repeating: "1", count: 10)
        XCTAssertTrue(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: caps, rows: arabic, numberRowCapacity: 10, numberRowTitles: digits))
        XCTAssertTrue(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: caps, rows: english, numberRowCapacity: 10, numberRowTitles: digits))
        // Any mismatch rejects the whole retitle before mutation.
        XCTAssertFalse(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: [11, 11], rows: arabic, numberRowCapacity: 10, numberRowTitles: digits))
        XCTAssertFalse(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: [11, 11, 8], rows: arabic, numberRowCapacity: 10, numberRowTitles: digits))
        XCTAssertFalse(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: caps, rows: [[], english[1], english[2]], numberRowCapacity: 10, numberRowTitles: digits))
        XCTAssertFalse(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: caps, rows: english, numberRowCapacity: 9, numberRowTitles: digits))
        XCTAssertFalse(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: [], rows: [], numberRowCapacity: 0, numberRowTitles: []))
        // Number row off: empty titles need no capacity.
        XCTAssertTrue(KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: caps, rows: english, numberRowCapacity: 0, numberRowTitles: []))
    }

    func testTrackpadStepFlipsForArabic() {
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: 8, isArabic: false), 1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: -8, isArabic: false), -1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: 8, isArabic: true), -1)
        XCTAssertEqual(KeyboardInputLogic.trackpadStep(delta: -8, isArabic: true), 1)
    }
}

final class PrefValidationTests: XCTestCase {
    func testUnknownThemeIdFallsBackToAuto() {
        XCTAssertEqual(PrefValidation.sanitizedThemeId("bogus", known: ["auto", "dark"]), "auto")
        XCTAssertEqual(PrefValidation.sanitizedThemeId("dark", known: ["auto", "dark"]), "dark")
    }

    func testColorComponentsClampAndRejectMalformed() {
        XCTAssertEqual(PrefValidation.clampedColorComponents("2,-1,0.5,1"), [1, 0, 0.5, 1])
        XCTAssertNil(PrefValidation.clampedColorComponents("1,2,3"))
        XCTAssertNil(PrefValidation.clampedColorComponents("a,b,c,d"))
        XCTAssertNil(PrefValidation.clampedColorComponents(""))
    }

    func testOnlyRealBoolCounts() {
        XCTAssertEqual(PrefValidation.boolValue(true), true)
        XCTAssertEqual(PrefValidation.boolValue(false), false)
        XCTAssertNil(PrefValidation.boolValue("yes"))
        XCTAssertNil(PrefValidation.boolValue("1"))
        XCTAssertNil(PrefValidation.boolValue(NSNumber(value: 1)))
        XCTAssertNil(PrefValidation.boolValue(NSNumber(value: 0)))
        XCTAssertNil(PrefValidation.boolValue(nil))
    }

    func testNumberRowToggleChangesSurfaceSignature() {
        let on = PrefValidation.surfaceSignature(theme: "dark|a|b", showNumberRow: true)
        let off = PrefValidation.surfaceSignature(theme: "dark|a|b", showNumberRow: false)
        XCTAssertNotEqual(on, off)
        XCTAssertEqual(on, PrefValidation.surfaceSignature(theme: "dark|a|b", showNumberRow: true))
    }

    func testFrequentEmojiCapped() {
        let raw = (0..<100).map { _ in "😀" }.joined(separator: " ")
        XCTAssertEqual(PrefValidation.sanitizedFrequent(raw).count, 32)
        XCTAssertEqual(PrefValidation.sanitizedFrequent("😀  🔥"), ["😀", "🔥"])
    }
}
