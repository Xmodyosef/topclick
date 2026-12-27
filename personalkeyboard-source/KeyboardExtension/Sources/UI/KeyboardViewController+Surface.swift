import UIKit
import AudioToolbox

// MARK: - KeyboardViewController + Surface (rebuild / language & shift surfaces)
extension KeyboardViewController {
    func rebuild() {
        hideKeyPreview()
        hideClipboardPanel()
        cancelEmojiTransientInteractions()
        releaseEmojiSurface()
        letterKeyButtons = []
        shiftKeyButton = nil
        palette = NaqraPalette.current()
        view.clipsToBounds = false
        view.backgroundColor = palette.background
        blurView.effect = nil
        blurView.backgroundColor = palette.background
        if let end = palette.backgroundGradientEnd {
            let grad: CAGradientLayer
            if let existing = blurView.layer.sublayers?.first(where: { $0.name == "naqra.bg" }) as? CAGradientLayer {
                grad = existing
            } else {
                grad = CAGradientLayer()
                grad.name = "naqra.bg"
                blurView.layer.insertSublayer(grad, at: 0)
            }
            grad.colors = [palette.background.cgColor, end.cgColor]
            grad.startPoint = CGPoint(x: 0, y: 0)
            grad.endPoint = CGPoint(x: 1, y: 1)
            grad.frame = blurView.bounds
        } else {
            blurView.layer.sublayers?.first(where: { $0.name == "naqra.bg" })?.removeFromSuperlayer()
        }
        heightConstraint?.constant = computedBoardHeight()

        let key = surfaceChromeKey()
        let chromeAlive = mountedChromeKey == key
            && bottomChrome?.superview === rootStack
            && middleStack.superview === rootStack
            && (page == .emoji ? topChrome == nil : topChrome?.superview === rootStack)

        if chromeAlive {
            autoreleasepool { clearMiddle() }
            fillMiddle()
            refreshKeptChromeTitles()
            if page == .letters {
                refreshSuggestions()
            }
        } else {
            mountFullSurface()
            mountedChromeKey = key
        }
        updateHeightForCurrentSize()
        refreshChromeIcons(in: view)
        view.setNeedsLayout()
    }

    /// Letter layouts for the current language/shift state.
    func activeLetterLayout() -> [[String]] {
        // Arabic: Shift key removed — always base rows; diacritics via long-press (#12/#13).
        // English: Shift toggles upper/lower in-place.
        if language == .arabic {
            return arabicRows
        }
        return isShifted ? englishUpper : englishLower
    }

    /// Wider key count shared by Arabic and English. Nil when the row counts differ,
    /// in which case language switching falls back to a middle rebuild.
    func sharedLetterCapacity() -> [Int]? {
        let sets = [arabicRows, englishLower, englishUpper]
        guard let count = sets.first?.count, count > 0, sets.allSatisfy({ $0.count == count }) else { return nil }
        return (0..<count).map { index in
            sets.map { $0[index].count }.max() ?? 0
        }
    }

    /// Show `titles` on the leading keys and hide the spare capacity. Hidden stack
    /// items take no width, so the visible keys match a freshly built row.
    @discardableResult
    func applyKeyTitles(_ titles: [String], to buttons: [UIButton]) -> Bool {
        guard buttons.count >= titles.count, !titles.isEmpty else { return false }
        let hint = language == .arabic ? "اضغط مطولاً لبدائل وحركات" : "Long press for alternates"
        for (col, title) in titles.enumerated() {
            let button = buttons[col]
            button.isHidden = false
            button.accessibilityElementsHidden = false
            button.isUserInteractionEnabled = true
            if button.title(for: .normal) != title {
                button.setTitle(title, for: .normal)
                button.titleLabel?.font = keyDisplayFont(for: title)
            }
            button.accessibilityLabel = title
            button.accessibilityHint = holdChoices(for: title).isEmpty ? nil : hint
        }
        if buttons.count > titles.count {
            for button in buttons[titles.count...] {
                button.isHidden = true
                button.accessibilityElementsHidden = true
                button.isUserInteractionEnabled = false
                button.setTitle("", for: .normal)
            }
        }
        return true
    }

    /// Show or hide the bottom period/delete pair without allocating a new bar.
    func morphBottom(emojiOn: Bool) {
        bottomPeriodButton?.isHidden = emojiOn
        bottomPeriodButton?.accessibilityElementsHidden = emojiOn
        bottomDeleteButton?.isHidden = !emojiOn
        bottomDeleteButton?.accessibilityElementsHidden = !emojiOn
        guard emojiOn, let mode = symbolsModeButton else { return }
        mode.setAttributedTitle(nil, for: .normal)
        mode.setTitle("ABC", for: .normal)
        mode.titleLabel?.font = KeyboardTypography.font(for: "ABC", size: 13, weight: .semibold)
        mode.accessibilityLabel = "العودة إلى لوحة الحروف"
    }

    /// Drop the letter or emoji middle before the other one is created, and keep the bottom bar.
    /// Leaving emoji after a full emoji mount may have no toolbar (topChrome == nil).
    /// Restore the toolbar in place instead of failing the swap and forcing a full rebuild
    /// only when bottom chrome is already gone.
    @discardableResult
    func swapEmojiSurface() -> Bool {
        guard bottomChrome?.superview === rootStack,
              middleStack.superview === rootStack,
              bottomPeriodButton != nil,
              bottomDeleteButton != nil else { return false }
        hideKeyPreview()
        hideClipboardPanel()
        cancelEmojiTransientInteractions()
        let opening = page == .emoji
        autoreleasepool {
            releaseEmojiSurface()
            clearMiddle()
        }
        if opening {
            topChrome?.isHidden = true
            fillMiddle()
            morphBottom(emojiOn: true)
        } else {
            // Emoji full mount never keeps a toolbar. Re-insert it when missing.
            if topChrome?.superview !== rootStack {
                let bar = makeToolbar()
                rootStack.insertArrangedSubview(bar, at: 0)
                topChrome = bar
            } else {
                topChrome?.isHidden = false
            }
            fillMiddle()
            morphBottom(emojiOn: false)
            refreshKeptChromeTitles()
            refreshSuggestions()
            emojiPack = []
            KeyboardDataLoader.clearEmojiCache()
        }
        mountedChromeKey = surfaceChromeKey()
        refreshChromeIcons(in: view)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        syncGlassLayers(in: view)
        return true
    }

    /// Language switch on the letters page: retitle the stable grid in
    /// place, allocating zero new key views. Two phases — full validation
    /// with no mutation first, then apply everything or nothing. Any
    /// guard failing returns false before a single setTitle/isHidden, and
    /// the caller remounts the middle instead. Owner device verdict
    /// 2026-12-27: remount also broke on switch, and the old retitle
    /// broke shape after partial mutation; this is the hardened form.
    @discardableResult
    func applyLanguageSurface() -> Bool {
        let before = LanguageDiagnostics.begin()
        let themeBefore = themeSignature
        let chromeBefore = mountedChromeKey
        if page == .emoji {
            refreshKeptChromeTitles()
            view.setNeedsLayout()
            LanguageDiagnostics.markAfterRender("surface", before: before,
                note: stabilityNote(themeBefore: themeBefore, chromeBefore: chromeBefore))
            return true
        }
        // Phase 1: validate only — no setTitle / isHidden below this line
        // until every guard has passed.
        guard page == .letters, letterGridStable, shiftKeyButton != nil else { return false }
        let rows = activeLetterLayout()
        let numberTitles = showNumberRow ? numberRow : []
        guard KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: letterKeyButtons.map(\.count), rows: rows,
            numberRowCapacity: numberRowButtons.count, numberRowTitles: numberTitles)
        else { return false }
        // Phase 2: mutate — validation guarantees every apply succeeds.
        if showNumberRow {
            _ = applyKeyTitles(numberTitles, to: numberRowButtons)
        }
        for (index, titles) in rows.enumerated() {
            _ = applyKeyTitles(titles, to: letterKeyButtons[index])
        }
        if let shift = shiftKeyButton {
            let showShift = language != .arabic
            shift.isHidden = !showShift
            shift.accessibilityElementsHidden = !showShift
            shift.isUserInteractionEnabled = showShift
            if showShift {
                shift.accessibilityLabel = "Shift"
                let name = isShifted ? "shift.fill" : "shift"
                let symbol = UIImage(systemName: name, withConfiguration: iconConfig)
                    ?? UIImage(systemName: "shift", withConfiguration: iconConfig)
                shift.setImage(symbol, for: .normal)
                paint(shift, chrome: .shift, emphasized: isShifted)
            }
        }
        hideKeyPreview()
        hideHoldPopup()
        refreshKeptChromeTitles()
        // No forced layoutIfNeeded on the language path: owner measurements
        // 2026-12-27 showed alternating +25/-25 MiB surface deltas under
        // Full Access with light paint already proven; forcing a full
        // layout+render inside the switch spikes the footprint peak.
        // Let the system lay out in its own cycle.
        view.setNeedsLayout()
        LanguageDiagnostics.markAfterRender("surface", before: before,
            note: stabilityNote(themeBefore: themeBefore, chromeBefore: chromeBefore))
        return true
    }

    /// Toggle shift by rewriting titles on existing keys — no full stack rebuild.
    /// Phase-1 validates the whole grid; only then titles and the Shift icon change.
    /// Falls back to a middle remount if the tracked grid is not stable.
    @discardableResult
    func applyShiftSurface() -> Bool {
        // Phase 1: validate only
        guard page == .letters, letterGridStable, shiftKeyButton != nil else {
            remountLetterMiddleForLanguage()
            return false
        }
        let rows = activeLetterLayout()
        guard KeyboardInputLogic.surfaceRetitleIsSafe(
            rowCapacities: letterKeyButtons.map { $0.count }, rows: rows,
            numberRowCapacity: 0, numberRowTitles: [])
        else {
            remountLetterMiddleForLanguage()
            return false
        }
        // Phase 2: mutate
        for (rowIndex, titles) in rows.enumerated() {
            _ = applyKeyTitles(titles, to: letterKeyButtons[rowIndex])
        }
        if let shift = shiftKeyButton {
            let name = isShifted ? "shift.fill" : "shift"
            let symbol = UIImage(systemName: name, withConfiguration: iconConfig)
                ?? UIImage(systemName: "shift", withConfiguration: iconConfig)
            shift.setImage(symbol, for: .normal)
            paint(shift, chrome: .shift, emphasized: isShifted)
        }
        return true
    }
}
