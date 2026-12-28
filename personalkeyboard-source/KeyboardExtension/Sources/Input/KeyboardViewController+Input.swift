import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - KeyboardViewController + Input (language, shift, delete, space, enter)
extension KeyboardViewController {
    func saveLanguage() { ThemeIO.set("lastLanguage", value: language == .english ? "en" : "ar") }
    /// Suggestions and autocorrect are removed. Call sites stay as no-ops.
    func refreshSuggestions() {}

    func scheduleLanguageRebuild() {
        guard !languageRebuildScheduled else { return }
        languageRebuildScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.languageRebuildScheduled = false
            // Language NEVER remounts the full chrome stack. Full chrome
            // remount under Allow Full Access was measured at +~26 MiB (44→70)
            // and is what killed the extension (available → ~5–8 MiB).
            // Diagnostic mode only forces a middle remount so A/B stays safe.
            if LanguageDiagnostics.mode == .rebuild {
                #if DEBUG
                NSLog("[Naqra.Keyboard] language forced remount (probe): %@", String(describing: self.language))
                #endif
                if self.page == .letters || self.page == .symbols {
                    self.remountLetterMiddleForLanguage()
                } else {
                    self.refreshKeptChromeTitles()
                }
                return
            }
            // Production (mode الحالي): in-place surface first, remount only
            // when phase-1 validation fails. Zero new key views on success.
            if self.applyLanguageSurface() { return }
            if self.page == .letters || self.page == .symbols {
                #if DEBUG
                NSLog("[Naqra.Keyboard] language middle remount: %@", String(describing: self.language))
                #endif
                self.remountLetterMiddleForLanguage()
                return
            }
            self.refreshKeptChromeTitles()
        }
    }

    /// Re-fill the letter grid in place without discarding the top/bottom chrome.
    func remountLetterMiddleForLanguage() {
        let before = LanguageDiagnostics.begin()
        let themeBefore = themeSignature
        let chromeBefore = mountedChromeKey
        hideKeyPreview()
        hideHoldPopup()
        hideClipboardPanel()
        autoreleasepool {
            clearMiddle()
            fillMiddle()
        }
        refreshKeptChromeTitles()
        refreshSuggestions()
        mountedChromeKey = surfaceChromeKey()
        updateHeightForCurrentSize()
        view.setNeedsLayout()
        LanguageDiagnostics.markAfterRender("remount", before: before, note: stabilityNote(themeBefore: themeBefore, chromeBefore: chromeBefore))
    }

    func toggleLanguage(returnToLetters: Bool = false) {
        let nextCode = KeyboardInputLogic.toggledLanguageCode(from: language == .arabic ? "ar" : "en")
        language = nextCode == "ar" ? .arabic : .english
        // Frozen on purpose (0.2.27 bundle): do NOT announce the internal
        // language to UIKit. The extension identity is ar/RTL; flipping
        // primaryLanguage to "en" under Full Access is the prime suspect
        // for the +25 MiB English-only peak (71 vs 45.5 Arabic).
        isShifted = false
        symbolPageIndex = 0
        if returnToLetters && page != .emoji {
            page = .letters
        }
        saveLanguage()
        scheduleLanguageRebuild()
    }

    func announceLanguage() {
        let announce = language == .arabic ? "العربية" : "English"
        UIAccessibility.post(notification: .announcement, argument: announce)
    }

    @objc func shiftTapped() {
        isShifted.toggle()
        applyShiftSurface()
        tapHaptic(.action)
    }

    @objc func deleteTouchDown() {
        textDocumentProxy.deleteBackward()
        playSystemClick(.delete)
        tapHaptic(.del)
        deleteTimer?.invalidate()
        let arm = Timer(timeInterval: 0.35, repeats: false) { [weak self] _ in
            let repeatTimer = Timer(timeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
            self?.deleteTimer = repeatTimer
            RunLoop.main.add(repeatTimer, forMode: .common)
        }
        deleteTimer = arm
        RunLoop.main.add(arm, forMode: .common)
    }

    @objc func deleteTouchUp() {
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteStartX = 0
    }

    @objc func deleteDrag(_ sender: UIButton, event: UIEvent) {
        guard let touch = event.allTouches?.first else { return }
        let x = touch.location(in: sender).x
        if deleteStartX == 0 { deleteStartX = x }
        if deleteStartX - x > 28 {
            deleteStartX = x
            let before = textDocumentProxy.documentContextBeforeInput ?? ""
            let n = KeyboardInputLogic.wordDeleteCount(beforeInput: before)
            for _ in 0..<n { textDocumentProxy.deleteBackward() }
        }
    }

    @objc func deleteTouchCancel() {
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteStartX = 0
    }

    @objc func spaceTouchDown(_ sender: UIButton, event: UIEvent) {
        spaceIsTrackpad = false
        spaceDidSwitchLanguage = false
        spaceTouchStartTime = Date()
        if let t = event.allTouches?.first {
            spaceStart = t.location(in: view)
            lastTrackpadX = spaceStart.x
        }
    }

    @objc func spaceDrag(_ sender: UIButton, event: UIEvent) {
        guard let t = event.allTouches?.first else { return }
        let p = t.location(in: view)
        // Quick clear flick on space switches language (Gboard-style), once
        // per touch. Slow drags stay trackpad caret movement below.
        if !spaceDidSwitchLanguage, let start = spaceTouchStartTime,
           KeyboardInputLogic.isLanguageSwipe(dx: p.x - spaceStart.x,
                                              elapsed: Date().timeIntervalSince(start)) {
            spaceDidSwitchLanguage = true
            spaceIsTrackpad = false
            toggleLanguage(returnToLetters: true)
            tapHaptic(.action)
            announceLanguage()
            return
        }
        guard trackpadOn, !spaceDidSwitchLanguage else { return }
        if abs(p.x - spaceStart.x) > 10 { spaceIsTrackpad = true }
        guard spaceIsTrackpad else { return }
        let delta = p.x - lastTrackpadX
        if abs(delta) >= 8 {
            let step = KeyboardInputLogic.trackpadStep(delta: delta, isArabic: language == .arabic)
            textDocumentProxy.adjustTextPosition(byCharacterOffset: step)
            lastTrackpadX = p.x
            tapHaptic(.move)
        }
    }

    @objc func spaceTouchUp() {
        spaceTouchStartTime = nil
        if spaceDidSwitchLanguage { spaceDidSwitchLanguage = false; return }
        if spaceIsTrackpad { spaceIsTrackpad = false; return }
        // Double-space is two ordinary spaces (owner order 2026-12-27).
        textDocumentProxy.insertText(" ")
        playSystemClick(.space)
        tapHaptic()
    }

    @objc func enterTapped() {
        textDocumentProxy.insertText("\n")
        playSystemClick(.enter)
        tapHaptic(.action)
    }

    @objc func dismissKeyboardAction() { dismissKeyboard() }
}
