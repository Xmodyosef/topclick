import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - KeyboardViewController + Emoji gestures & skin tones
extension KeyboardViewController {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer is UILongPressGestureRecognizer {
            // A moving finger is a scroll, not a skin-tone hold.
            if let cv = emojiCollection, cv.isDragging || cv.isDecelerating { return false }
            return true
        }
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        // Category pan must not steal vertical scroll.
        if gestureRecognizer !== emojiSkinLongPress {
            let v = pan.velocity(in: pan.view)
            let tr = pan.translation(in: pan.view)
            if abs(v.x) + abs(v.y) > 0 {
                return abs(v.x) > abs(v.y) * 1.25
            }
            return abs(tr.x) > abs(tr.y) * 1.25
        }
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Skin long-press never shares with scroll/pan.
        if gestureRecognizer is UILongPressGestureRecognizer || otherGestureRecognizer is UILongPressGestureRecognizer {
            return false
        }
        return false
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        if scrollView === emojiCollection {
            closeSkinPicker()
        }
    }

    // MARK: - Emoji skin tones (Apple-like long-press)

    @objc func emojiSkinLongPressed(_ gesture: UILongPressGestureRecognizer) {
        guard page == .emoji, let cv = emojiCollection else { return }
        let loc = gesture.location(in: cv)
        switch gesture.state {
        case .began:
            guard let indexPath = cv.indexPathForItem(at: loc),
                  emojiPack.indices.contains(emojiCategoryIndex),
                  emojiPack[emojiCategoryIndex].items.indices.contains(indexPath.item) else {
                return
            }
            let base = emojiPack[emojiCategoryIndex].items[indexPath.item]
            guard let tones = KeyboardDataLoader.skinTones(for: base) else { return }
            // Session is independent of the bar. dismissSkinBar must not clear it.
            skinSession = SkinSession(base: base, tones: Array(tones.prefix(6)), armedIndex: nil)
            emojiSkinBase = base
            showEmojiSkinBar(tones: skinSession?.tones ?? [], from: indexPath, in: cv)
            guard emojiSkinBar != nil else {
                endSkinSession()
                return
            }
            cv.isScrollEnabled = false
            tapHaptic(.action)
        case .changed:
            guard let bar = emojiSkinBar, skinSession != nil else { return }
            let p = gesture.location(in: bar)
            let idx = skinToneIndex(at: p, in: bar)
            skinSession?.armedIndex = idx
            emojiSkinArmedIndex = idx
            highlightSkinTone(idx)
        case .ended:
            // Insert from the session first, then tear the bar and the session down.
            emojiCollection?.isScrollEnabled = true
            let idx: Int?
            if let bar = emojiSkinBar {
                let p = gesture.location(in: bar)
                idx = skinToneIndex(at: p, in: bar) ?? skinSession?.armedIndex
            } else {
                idx = skinSession?.armedIndex
            }
            commitSkinTone(idx)
            dismissSkinBar()
            endSkinSession()
        case .cancelled, .failed:
            emojiCollection?.isScrollEnabled = true
            dismissSkinBar()
            endSkinSession()
        default:
            break
        }
    }

    func showEmojiSkinBar(tones: [String], from indexPath: IndexPath, in cv: UICollectionView) {
        dismissSkinBar()
        guard let cell = cv.cellForItem(at: indexPath) else { return }
        let host = view!
        let bar = UIView()
        bar.backgroundColor = palette.key.withAlphaComponent(1)
        paintGlassSurface(bar)
        bar.isOpaque = true
        bar.layer.cornerRadius = 12
        bar.layer.cornerCurve = .continuous
        bar.layer.borderWidth = 0.5
        bar.layer.borderColor = palette.accent.withAlphaComponent(0.35).cgColor
        bar.layer.shadowOpacity = 0
        bar.translatesAutoresizingMaskIntoConstraints = true

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fillEqually
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(stack)

        var buttons: [UIButton] = []
        let preferred = KeyboardDataLoader.preferredSkinToneIndex()
        for (i, tone) in tones.prefix(6).enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(tone, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 22)
            b.tag = i
            b.backgroundColor = (i == min(preferred, tones.count - 1))
                ? palette.accent.withAlphaComponent(0.28)
                : .clear
            b.layer.cornerRadius = 8
            // Visual only. The long-press owns the finger; buttons must not eat the drag.
            b.isUserInteractionEnabled = false
            stack.addArrangedSubview(b)
            buttons.append(b)
        }
        emojiSkinButtons = buttons

        let pad: CGFloat = 6
        let barW = min(host.bounds.width - 16, CGFloat(max(tones.count, 1)) * 44 + pad * 2)
        let barH: CGFloat = 48
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: pad),
            stack.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -pad),
            stack.topAnchor.constraint(equalTo: bar.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -4)
        ])

        let cellFrame = cell.convert(cell.bounds, to: host)
        var x = cellFrame.midX - barW / 2
        x = max(8, min(x, host.bounds.width - barW - 8))
        // Always above the cell, even over the category tabs. Never drop below.
        // If the strip would leave the keyboard, pin it to the top edge.
        let inset: CGFloat = 4
        var y = cellFrame.minY - barH - 6
        y = min(max(inset, y), max(inset, host.bounds.height - barH - inset))
        bar.frame = CGRect(x: x, y: y, width: barW, height: barH)
        host.addSubview(bar)
        host.bringSubviewToFront(bar)
        bar.layoutIfNeeded()
        emojiSkinBar = bar
        emojiSkinArmedIndex = nil
    }

    /// Inserts the tone stored on the live SkinSession. Never re-looks up emojiSkinBase.
    func commitSkinTone(_ idx: Int?) {
        guard let session = skinSession, let idx, session.tones.indices.contains(idx) else { return }
        KeyboardDataLoader.setPreferredSkinToneIndex(idx)
        let chosen = session.tones[idx]
        textDocumentProxy.insertText(chosen)
        playSystemClick(.emoji)
        rememberEmoji(chosen)
        tapHaptic()
    }

    func highlightSkinTone(_ idx: Int?) {
        for (i, b) in emojiSkinButtons.enumerated() {
            b.backgroundColor = (i == idx)
                ? palette.accent.withAlphaComponent(0.45)
                : .clear
        }
    }

    func skinToneIndex(at point: CGPoint, in bar: UIView) -> Int? {
        guard !emojiSkinButtons.isEmpty else { return nil }
        bar.layoutIfNeeded()
        for b in emojiSkinButtons {
            let f = b.convert(b.bounds, to: bar).insetBy(dx: -4, dy: -10)
            if f.width > 1, f.contains(point) { return b.tag }
        }
        // Band fallback: finger may sit slightly above the glyphs while still on the strip.
        guard point.y >= -16, point.y <= bar.bounds.height + 16, bar.bounds.width > 1 else { return nil }
        let idx = Int(floor(point.x / (bar.bounds.width / CGFloat(emojiSkinButtons.count))))
        guard emojiSkinButtons.indices.contains(idx) else { return nil }
        return emojiSkinButtons[idx].tag
    }

    /// UI only. Does not touch SkinSession.
    func dismissSkinBar() {
        emojiSkinBar?.removeFromSuperview()
        emojiSkinBar = nil
        emojiSkinButtons = []
    }

    /// Clears the long-press session after a commit or a real cancel.
    func endSkinSession() {
        skinSession = nil
        emojiSkinBase = ""
        emojiSkinArmedIndex = nil
    }

    /// Dismiss the strip and end the session (tab change, scroll, cancel).
    func closeSkinPicker() {
        dismissSkinBar()
        endSkinSession()
    }

    func rememberEmoji(_ item: String) {
        var items = (ThemeIO.string("frequentEmoji") ?? "").split(separator: " ").map(String.init)
        items.removeAll { $0 == item }
        items.insert(item, at: 0)
        ThemeIO.set("frequentEmoji", value: items.prefix(32).joined(separator: " "))
    }
}
