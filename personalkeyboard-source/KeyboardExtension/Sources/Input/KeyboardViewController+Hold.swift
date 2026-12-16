import UIKit

// MARK: - KeyboardViewController + Hold (long-press + char press)
extension KeyboardViewController {
    func keyDisplayFont(for key: String) -> UIFont {
        if page == .symbols && KeyboardGlyphMetrics.usesSymbolScale(key) {
            return KeyboardTypography.font(for: key, size: KeyboardGlyphMetrics.pointSize(for: key), weight: .medium)
        }
        return KeyboardTypography.font(for: key, size: KeyboardGlyphMetrics.letterPointSize, weight: .medium)
    }

    /// Symbol title with its optical baseline shift; paint() re-inks the
    /// attributed title on every theme change so the color never goes stale.
    func symbolAttributedTitle(_ t: String) -> NSAttributedString {
        NSAttributedString(string: t, attributes: [
            .font: keyDisplayFont(for: t),
            .baselineOffset: KeyboardGlyphMetrics.baselineOffset(for: t)
        ])
    }

    func charKey(_ t: String, rowIdx: Int) -> UIButton {
        let b = KeyButton(type: .system)
        b.setTitle(t, for: .normal)
        b.titleLabel?.font = keyDisplayFont(for: t)
        if page == .symbols && KeyboardGlyphMetrics.usesSymbolScale(t) {
            b.setAttributedTitle(symbolAttributedTitle(t), for: .normal)
        }
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        // 0.62 crushed wide glyphs (﷼) far below letter quality.
        b.titleLabel?.minimumScaleFactor = 0.8
        paint(b)
        b.tag = rowIdx
        b.accessibilityLabel = t
        let alts = holdChoices(for: t)
        if !holdChoices(for: t).isEmpty {
            b.accessibilityHint = language == .arabic
                ? "اضغط مطولاً لبدائل وحركات"
                : "Long press for alternates"
        }
        b.addTarget(self, action: #selector(charDown(_:)), for: .touchDown)
        b.addTarget(self, action: #selector(charDrag(_:event:)), for: .touchDragInside)
        b.addTarget(self, action: #selector(charDrag(_:event:)), for: .touchDragOutside)
        b.addTarget(self, action: #selector(charUp(_:)), for: [.touchUpInside, .touchUpOutside])
        b.addTarget(self, action: #selector(charCancel(_:)), for: .touchCancel)
        return b
    }

    @objc func charDown(_ sender: UIButton) {
        let key = sender.title(for: .normal) ?? ""
        holdChoice = key
        downText = key
        pendingInserted = false
        holdTimer?.invalidate()
        holdTimer = nil
        hideHoldPopup()
        guard !key.isEmpty else { return }
        textDocumentProxy.insertText(key)
        pendingInserted = true
        let row = sender.tag
        let sound: TapSoundEngine.Sound = row == 0 ? .rowTop : (row == 1 ? .rowMid : .rowBot)
        playSystemClick(sound)
        tapHaptic()
        // Visual only, after the insert. charKey is letters, digits, and symbols — not shift, space, delete, or emoji.
        pulseKeyDown(sender)
        showKeyPreview(key, from: sender)
        guard !holdChoices(for: key).isEmpty else { return }
        let timer = Timer(timeInterval: SharedKeyboardData.holdDelaySeconds(), repeats: false) { [weak self] _ in
            self?.showHoldPopup(from: sender)
        }
        holdTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func charDrag(_ sender: UIButton, event: UIEvent) {
        guard let popup = holdPopup, let touch = event.allTouches?.first else { return }
        let p = touch.location(in: popup)
        for v in popup.subviews {
            guard let b = v as? UIButton else { continue }
            let inside = b.frame.insetBy(dx: -4, dy: -10).contains(p)
            let idle = holdPopupIdleColor()
            let active = holdPopupActiveColor()
            b.backgroundColor = inside ? active : idle
            if inside {
                let title = b.title(for: .normal) ?? ""
                if !title.isEmpty { holdChoice = title }
            }
        }
    }

    /// Drops the letter typed on touch-down so a long-press choice replaces it instead of repeating it.
    func undoProvisionalInsert() {
        // The touch-down character is inserted once; do not undo it a second time
        // after the long-press popup has already removed it.
        guard pendingInserted else { return }
        guard !downText.isEmpty else {
            pendingInserted = false
            return
        }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if before.hasSuffix(downText) {
            for _ in 0..<downText.count {
                textDocumentProxy.deleteBackward()
            }
        } else if pendingInserted {
            textDocumentProxy.deleteBackward()
        }
        pendingInserted = false
    }

    @objc func charUp(_ sender: UIButton) {
        holdTimer?.invalidate()
        holdTimer = nil
        hideKeyPreview()
        pulseKeyUp(sender)
        if holdPopup != nil {
            let text = holdChoice.isEmpty ? downText : holdChoice
            hideHoldPopup()
            undoProvisionalInsert()
            if !text.isEmpty { textDocumentProxy.insertText(text) }
            tapHaptic(.action)
        } else if !pendingInserted {
            let text = sender.title(for: .normal) ?? downText
            if !text.isEmpty { textDocumentProxy.insertText(text) }
        }
        pendingInserted = false
        if page == .letters, language == .english, isShifted {
            isShifted = false
            applyShiftSurface()
        }
    }

    @objc func charCancel(_ sender: UIButton) {
        holdTimer?.invalidate()
        holdTimer = nil
        hideKeyPreview()
        pulseKeyUp(sender)
        let restore = holdPopup != nil && !pendingInserted
        hideHoldPopup()
        if restore, !downText.isEmpty {
            textDocumentProxy.insertText(downText)
        }
        pendingInserted = false
    }

    func holdPopupIdleColor() -> UIColor {
        // Distinct solid surface above key chrome (not a near-transparent mix).
        mix(palette.key, palette.background, t: 0.42).withAlphaComponent(1)
    }

    func holdPopupActiveColor() -> UIColor {
        palette.accent.withAlphaComponent(1)
    }

    func showHoldPopup(from button: UIButton) {
        guard let key = button.title(for: .normal) else { return }
        let items = holdChoices(for: key)
        guard !items.isEmpty else { return }
        hideKeyPreview()
        undoProvisionalInsert()
        hideHoldPopup()
        let bar = UIStackView()
        bar.axis = .horizontal
        bar.spacing = 4
        bar.alignment = .center
        bar.translatesAutoresizingMaskIntoConstraints = false
        let popupBG = holdPopupIdleColor()
        let popupFG = palette.text
        let activeBG = holdPopupActiveColor()
        bar.backgroundColor = popupBG
        paintGlassSurface(bar, corner: 10)
        bar.layer.cornerRadius = 10
        bar.layer.cornerCurve = .continuous
        bar.layer.borderWidth = 1
        bar.layer.borderColor = (palette.blurDark ? UIColor.white.withAlphaComponent(0.22) : UIColor.black.withAlphaComponent(0.14)).cgColor
        bar.isLayoutMarginsRelativeArrangement = true
        bar.layoutMargins = UIEdgeInsets(top: 6, left: 6, bottom: 6, right: 6)
        bar.isOpaque = true
        bar.clipsToBounds = true
        holdChoice = items[0]
        for (i, item) in items.enumerated() {
            // Classic title path only — never UIButton.Configuration (wipes setTitle).
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = KeyboardTypography.font(for: item, size: 24, weight: .medium)
            b.setTitleColor(i == 0 ? .white : popupFG, for: .normal)
            b.backgroundColor = i == 0 ? activeBG : popupBG
            b.isOpaque = true
            b.layer.cornerRadius = 10
            b.contentEdgeInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)
            b.accessibilityLabel = item
            b.addTarget(self, action: #selector(holdAltTapped(_:)), for: .touchUpInside)
            bar.addArrangedSubview(b)
        }
        view.addSubview(bar)
        let frame = button.convert(button.bounds, to: view)
        let popupH: CGFloat = 52
        var top = frame.minY - 8 - popupH
        if top < 4 {
            top = min(frame.maxY + 6, max(view.bounds.height - popupH - 4, 4))
        }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: view.topAnchor, constant: top),
            bar.heightAnchor.constraint(equalToConstant: popupH)
        ])
        let center = bar.centerXAnchor.constraint(equalTo: view.leftAnchor, constant: frame.midX)
        center.priority = .defaultHigh
        center.isActive = true
        bar.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 6).isActive = true
        bar.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -6).isActive = true
        bar.layoutIfNeeded()
        holdPopup = bar
        tapHaptic()
    }

    /// Tap an alternate (not only drag-select). Marks pending so charUp does not double-insert.
    @objc func holdAltTapped(_ sender: UIButton) {
        let text = sender.title(for: .normal) ?? holdChoice
        holdChoice = text
        holdTimer?.invalidate()
        holdTimer = nil
        hideHoldPopup()
        undoProvisionalInsert()
        if !text.isEmpty {
            textDocumentProxy.insertText(text)
            tapHaptic(.action)
        }
        // Block charUp from inserting the base key again.
        pendingInserted = true
    }

    func hideHoldPopup() {
        holdPopup?.removeFromSuperview()
        holdPopup = nil
    }

    func pulseKeyDown(_ button: UIButton) {
        // Press feedback lives in KeyButton.isHighlighted; the preview
        // bubble is the letter pop. No transform fight between the two.
    }

    func pulseKeyUp(_ button: UIButton) {
        UIView.animate(withDuration: 0.28, delay: 0, usingSpringWithDamping: 0.8,
                       initialSpringVelocity: 0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) {
            button.transform = .identity
        }
    }

    func ensureKeyPreview() -> UILabel {
        if let keyPreview { return keyPreview }
        let label = UILabel()
        label.font = .systemFont(ofSize: 32, weight: .medium)
        label.textAlignment = .center
        label.isUserInteractionEnabled = false
        label.isOpaque = true
        label.clipsToBounds = true
        label.layer.cornerRadius = 14
        label.layer.cornerCurve = .continuous
        label.layer.borderWidth = 1
        keyPreview = label
        return label
    }

    /// One bubble, moved onto the pressed key. Stays inside the keyboard bounds.
    func showKeyPreview(_ text: String, from button: UIButton) {
        let label = ensureKeyPreview()
        label.text = text
        label.font = keyDisplayFont(for: text)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.62
        label.textColor = palette.text
        label.backgroundColor = palette.key
        label.layer.borderColor = (palette.keyGradientTop != nil ? palette.accent.withAlphaComponent(0.45) : (palette.blurDark ? UIColor.white.withAlphaComponent(0.22) : UIColor.black.withAlphaComponent(0.14))).cgColor
        if label.superview !== view {
            view.addSubview(label)
        }
        view.bringSubviewToFront(label)
        label.isHidden = false
        let key = button.convert(button.bounds, to: view)
        let width = min(max(key.width + 18, 52), 88)
        let height: CGFloat = 58
        let bounds = view.bounds
        let x = min(max(4, key.midX - width / 2), max(4, bounds.width - width - 4))
        let above = key.minY - height - 4
        let y: CGFloat
        if above >= 4 {
            y = above
        } else {
            // Top row: sit on the toolbar inside the board instead of drawing outside it.
            y = 4
        }
        label.frame = CGRect(x: x, y: y, width: width, height: height)
    }

    func hideKeyPreview() {
        keyPreview?.isHidden = true
    }
}
