import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - KeyboardViewController + Actions
extension KeyboardViewController {
    func persistAccess() { ThemeIO.set("hasFullAccess", value: hasFullAccess) }
    func loadPrefs() {
        persistAccess()
        if page != .emoji { page = .letters }
        let raw = ThemeIO.string("lastLanguage") ?? "ar"
        language = raw == "en" ? .english : .arabic
        // primaryLanguage stays frozen at the ar identity (see toggleLanguage).
    }
    func listenPrefs() {
        let me = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            me,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let vc = Unmanaged<KeyboardViewController>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    // The app writes several keys per change (theme + stamp,
                    // seven special-key slots); coalesce the burst into one
                    // refresh/rebuild instead of rebuilding per write.
                    vc.prefsWorkItem?.cancel()
                    let work = DispatchWorkItem { [weak vc] in
                        guard let vc else { return }
                        ThemeIO.refresh()
                        TapSoundEngine.shared.configure(
                            enabled: ThemeIO.bool("sounds") ?? false,
                            choice: ThemeIO.string("soundChoice") ?? "system"
                        )
                        vc.applyThemeFromGroupIfNeeded()
                    }
                    vc.prefsWorkItem = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
                }
            },
            "app.personal.PersonalKeyboard.prefs" as CFString,
            nil,
            .deliverImmediately
        )
    }
    /// Create the Translation UIHostingController once, on demand.
    /// Idempotent: second call is a no-op while the host is alive.
    func attachBridge() {
        guard translationHost == nil else { return }
        let host = UIHostingController(rootView: TranslationBridgeView(model: translationModel))
        translationHost = host
        addChild(host)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.widthAnchor.constraint(equalToConstant: 1),
            host.view.heightAnchor.constraint(equalToConstant: 1),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor)
        ])
        host.didMove(toParent: self)
    }

    /// Drop the Translation host under memory pressure. Next translate recreates it.
    func detachTranslationBridge() {
        guard let host = translationHost else { return }
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
        translationHost = nil
    }
    @objc func copyPasteTapped() {
        guard !clipboardLongPressInProgress else { return }
        // Short tap: copy selection OR paste live with iOS-style toast — never open the history list.
        if let selected = textDocumentProxy.selectedText, !selected.isEmpty {
            copyNow()
            return
        }
        pasteNow()
    }
    func copyNow() {
        guard hasFullAccess else {
            showNotice("النسخ يحتاج تفعيل الوصول الكامل للوحة")
            return
        }
        persistAccess()
        guard let text = textDocumentProxy.selectedText, !text.isEmpty else {
            showNotice("حدّد النص أولًا، ثم اضغط زر النسخ")
            return
        }
        UIPasteboard.general.string = text
        ClipboardHistory.shared.add(text)
        showNotice("تم النسخ")
        tapHaptic()
    }
    func pasteNow() {
        guard hasFullAccess else {
            showNotice("اللصق يحتاج تفعيل الوصول الكامل للوحة")
            return
        }
        persistAccess()
        if let text = UIPasteboard.general.string, !text.isEmpty {
            textDocumentProxy.insertText(text)
            playSystemClick(.rowMid)
            showNotice("تم اللصق")
            tapHaptic()
        } else {
            showNotice("الحافظة فارغة")
        }
    }
    @objc func translateTapped() {
        guard hasFullAccess else {
            showNotice("الترجمة تحتاج تفعيل الوصول الكامل للوحة")
            return
        }
        persistAccess()
        guard #available(iOS 18.0, *) else {
            showNotice("الترجمة تتطلب iOS 18 أو أحدث")
            return
        }
        guard let text = textDocumentProxy.selectedText, !text.isEmpty else {
            showNotice("حدّد النص الذي تريد ترجمته أولًا")
            return
        }
        pendingTranslationText = text
        let arabicCount = text.unicodeScalars.filter { $0.value >= 0x0600 && $0.value <= 0x06FF }.count
        let translateToEnglish = arabicCount >= max(1, text.count / 4)
        translationModel.sourceLang = translateToEnglish ? "ar" : "en"
        translationModel.targetLang = translateToEnglish ? "en" : "ar"
        // Lazy: pay UIHostingController + Translation cost only when the user translates.
        attachBridge()
        translationModel.sourceText = text
        translationModel.token += 1
    }
    func applyTranslation(_ text: String) {
        guard !text.isEmpty else {
            showNotice("لم تصل نتيجة ترجمة")
            return
        }
        guard textDocumentProxy.selectedText == pendingTranslationText else {
            showNotice("تغيّر التحديد؛ حدّد النص مرة أخرى وأعد المحاولة")
            return
        }
        textDocumentProxy.insertText(text)
        pendingTranslationText = ""
        tapHaptic(.action)
    }
}
