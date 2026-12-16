import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - LTR emoji grid (index 0 always top-left; never mirrors under Arabic RTL)
final class LTREmojiGridLayout: UICollectionViewLayout {
    /// Fixed column count matches 0.1 density and Apple-like LTR reading order.
    var columns: Int = 8
    private var columnCount = 8
    private var itemCount = 0
    private var side: CGFloat = 0
    private var contentHeight: CGFloat = 0
    private var contentWidth: CGFloat = 0

    override var collectionViewContentSize: CGSize {
        CGSize(width: contentWidth, height: contentHeight)
    }

    override func prepare() {
        guard let cv = collectionView else { return }
        contentWidth = max(cv.bounds.width - cv.adjustedContentInset.left - cv.adjustedContentInset.right, 1)
        columnCount = max(columns, 1)
        side = floor(contentWidth / CGFloat(columnCount))
        itemCount = cv.numberOfItems(inSection: 0)
        let rows = itemCount == 0 || side <= 0 ? 0 : (itemCount + columnCount - 1) / columnCount
        contentHeight = CGFloat(rows) * side
    }

    /// Index 0 stays on the left. Attributes are built only for rows that intersect `rect`.
    private func frame(for item: Int) -> CGRect {
        let row = item / columnCount
        let col = item % columnCount
        return CGRect(x: CGFloat(col) * side, y: CGFloat(row) * side, width: side, height: side)
    }

    private func attributes(for item: Int) -> UICollectionViewLayoutAttributes {
        let attrs = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: item, section: 0))
        attrs.frame = frame(for: item)
        return attrs
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard itemCount > 0, side > 0, columnCount > 0 else { return [] }
        let first = max(0, Int(floor(rect.minY / side)))
        let last = min((itemCount - 1) / columnCount, Int(floor((rect.maxY - 0.01) / side)))
        guard last >= first else { return [] }
        var out: [UICollectionViewLayoutAttributes] = []
        out.reserveCapacity((last - first + 1) * columnCount)
        for row in first...last {
            let start = row * columnCount
            let end = min(start + columnCount, itemCount)
            for item in start..<end where frame(for: item).intersects(rect) {
                out.append(attributes(for: item))
            }
        }
        return out
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard indexPath.item >= 0, indexPath.item < itemCount, side > 0 else { return nil }
        return attributes(for: indexPath.item)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        newBounds.width != (collectionView?.bounds.width ?? newBounds.width)
    }
}

// MARK: - KeyboardViewController + Emoji
extension KeyboardViewController {
    /// One grid only (current category). Multiple CollectionViews exhaust keyboard-extension memory
    /// and silently drop categories — that is why emoji looked "incomplete".
    func makeEmojiTabs() -> UIView {
        let wrap = UIStackView()
        wrap.axis = .horizontal
        wrap.spacing = 6
        // Emoji categories always begin at the left edge in both Arabic and English.
        wrap.semanticContentAttribute = .forceLeftToRight
        let scroller = UIScrollView()
        scroller.showsHorizontalScrollIndicator = false
        scroller.semanticContentAttribute = .forceLeftToRight
        let s = UIStackView()
        s.axis = .horizontal
        s.spacing = 4
        s.semanticContentAttribute = .forceLeftToRight
        s.translatesAutoresizingMaskIntoConstraints = false
        scroller.addSubview(s)
        emojiTabs = s
        for (i, pack) in emojiPack.enumerated() {
            let b = control(pack.icon, #selector(emojiTab(_:)), font: 20, chrome: .emoji)
            b.tag = i
            b.backgroundColor = i == emojiCategoryIndex
                ? palette.accent.withAlphaComponent(1)
                : palette.key.withAlphaComponent(1)
            b.widthAnchor.constraint(equalToConstant: 44).isActive = true
            s.addArrangedSubview(b)
        }
        NSLayoutConstraint.activate([
            s.leadingAnchor.constraint(equalTo: scroller.contentLayoutGuide.leadingAnchor, constant: 2),
            s.trailingAnchor.constraint(equalTo: scroller.contentLayoutGuide.trailingAnchor, constant: -2),
            s.topAnchor.constraint(equalTo: scroller.contentLayoutGuide.topAnchor),
            s.bottomAnchor.constraint(equalTo: scroller.contentLayoutGuide.bottomAnchor),
            s.heightAnchor.constraint(equalTo: scroller.frameLayoutGuide.heightAnchor)
        ])
        wrap.addArrangedSubview(scroller)
        lockHeight(wrap, 36)
        return wrap
    }

    func makeEmojiPager() -> UIView {
        let host = UIView()
        host.translatesAutoresizingMaskIntoConstraints = false
        host.clipsToBounds = true
        host.semanticContentAttribute = .forceLeftToRight
        lockHeight(host, emojiPagerHeight())

        let layout = LTREmojiGridLayout()
        layout.columns = 8
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.backgroundColor = .clear
        cv.dataSource = self
        cv.delegate = self
        cv.tag = 0
        cv.alwaysBounceVertical = true
        cv.delaysContentTouches = false
        cv.canCancelContentTouches = true
        cv.decelerationRate = .normal
        // Grid stays LTR in every language (index 0 is the top-left cell).
        cv.semanticContentAttribute = .forceLeftToRight
        cv.register(EmojiCell.self, forCellWithReuseIdentifier: "e")
        cv.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(cv)
        NSLayoutConstraint.activate([
            cv.topAnchor.constraint(equalTo: host.topAnchor),
            cv.bottomAnchor.constraint(equalTo: host.bottomAnchor),
            cv.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            cv.trailingAnchor.constraint(equalTo: host.trailingAnchor)
        ])
        emojiCollection = cv
        emojiPager = host
        // Horizontal pan switches categories — single CV only (no multi-CV / Jetsam).
        let pan = UIPanGestureRecognizer(target: self, action: #selector(emojiCategoryPanned(_:)))
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        cv.addGestureRecognizer(pan)

        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(emojiSkinLongPressed(_:)))
        longPress.minimumPressDuration = 0.45
        // A real scroll must win. Cancelling touches was what made the grid stick to the finger.
        longPress.allowableMovement = 12
        longPress.delegate = self
        longPress.cancelsTouchesInView = false
        longPress.delaysTouchesBegan = false
        cv.addGestureRecognizer(longPress)
        emojiSkinLongPress = longPress
        // Do not require(toFail:) the long-press. That held every swipe for 0.45s.

        return host
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        // Single vertical grid — no page index sync.
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        guard emojiPack.indices.contains(emojiCategoryIndex) else { return 0 }
        return emojiPack[emojiCategoryIndex].items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "e", for: indexPath) as! EmojiCell
        guard emojiPack.indices.contains(emojiCategoryIndex),
              emojiPack[emojiCategoryIndex].items.indices.contains(indexPath.item) else {
            cell.label.text = ""
            cell.paint(palette)
            return cell
        }
        cell.label.text = emojiPack[emojiCategoryIndex].items[indexPath.item]
        cell.paint(palette)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard emojiPack.indices.contains(emojiCategoryIndex),
              emojiPack[emojiCategoryIndex].items.indices.contains(indexPath.item) else { return }
        let base = emojiPack[emojiCategoryIndex].items[indexPath.item]
        closeSkinPicker()
        let item = KeyboardDataLoader.resolvedEmoji(base)
        textDocumentProxy.insertText(item)
        playSystemClick(.emoji)
        rememberEmoji(item)
        tapHaptic()
    }

    // Cell size is owned by LTREmojiGridLayout (always LTR, 8 columns).
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = max(collectionView.bounds.width - collectionView.adjustedContentInset.left - collectionView.adjustedContentInset.right, 1)
        let side = floor(width / 8)
        return CGSize(width: side, height: side)
    }

    @objc func emojiTab(_ sender: UIButton) {
        guard emojiPack.indices.contains(sender.tag) else { return }
        resetSpaceTapSequence()
        closeSkinPicker()
        emojiCategoryIndex = sender.tag
        refreshTabs()
        resetEmojiGridTransform(animated: false)
        emojiCollection?.setContentOffset(.zero, animated: false)
        emojiCollection?.collectionViewLayout.invalidateLayout()
        emojiCollection?.reloadData()
        tapHaptic(.move)
    }

    @objc func emojiTapped() {
        resetSpaceTapSequence()
        if page == .emoji {
            page = .letters
        } else {
            page = .emoji
            emojiCategoryIndex = min(emojiCategoryIndex, max(emojiPack.count - 1, 0))
        }
        if !swapEmojiSurface() {
            rebuild()
        }
        tapHaptic()
    }

    func refreshTabs() {
        guard let emojiTabs else { return }
        for (index, view) in emojiTabs.arrangedSubviews.enumerated() {
            guard let button = view as? UIButton else { continue }
            button.backgroundColor = index == emojiCategoryIndex
                ? palette.accent.withAlphaComponent(1)
                : palette.key.withAlphaComponent(1)
            button.accessibilityTraits = index == emojiCategoryIndex ? [.button, .selected] : [.button]
        }
        // Keep the selected tab visible in the horizontal strip.
        guard emojiTabs.arrangedSubviews.indices.contains(emojiCategoryIndex),
              let button = emojiTabs.arrangedSubviews[emojiCategoryIndex] as? UIButton,
              let scroll = button.superview?.superview as? UIScrollView else { return }
        let frame = button.convert(button.bounds, to: scroll)
        scroll.scrollRectToVisible(frame.insetBy(dx: -12, dy: 0), animated: true)
    }

    private func resetEmojiGridTransform(animated: Bool) {
        guard let host = emojiPager else { return }
        let apply = { host.transform = .identity }
        if animated {
            UIView.animate(withDuration: 0.22, delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: 0.4, options: [.beginFromCurrentState, .allowUserInteraction]) {
                apply()
            }
        } else {
            apply()
        }
    }

    /// Interactive horizontal scrub: full-width exit/enter, single CV, no reload while dragging.
    @objc func emojiCategoryPanned(_ gesture: UIPanGestureRecognizer) {
        guard let host = emojiPager else { return }
        let translation = gesture.translation(in: host)
        let velocity = gesture.velocity(in: host)
        let width = max(host.bounds.width, 1)

        switch gesture.state {
        case .began:
            resetSpaceTapSequence()
            emojiTransitionGeneration &+= 1
            closeSkinPicker()
            // Scroll stays on until the finger is clearly horizontal.

        case .changed:
            if abs(translation.x) < 16 || abs(translation.x) < abs(translation.y) * 1.4 {
                host.transform = .identity
                break
            }
            if emojiCollection?.isScrollEnabled != false {
                emojiCollection?.isScrollEnabled = false
            }
            if emojiSwipeSnapshot == nil, let snap = host.snapshotView(afterScreenUpdates: false) {
                snap.frame = host.bounds
                snap.isUserInteractionEnabled = false
                host.addSubview(snap)
                emojiSwipeSnapshot = snap
            }
            // Respect the grab point: subtract the 16pt hysteresis so the
            // page does not jump when tracking starts (Apple §2/§10).
            var tx = translation.x - (translation.x > 0 ? 16 : -16)
            let atStart = emojiCategoryIndex <= 0
            let atEnd = emojiCategoryIndex >= emojiPack.count - 1
            if (atStart && tx > 0) || (atEnd && tx < 0) {
                // Progressive rubber-band resistance, not a hard stop (§9).
                let overshoot = abs(tx)
                tx = (tx > 0 ? 1 : -1) * (overshoot * width * 0.55) / (width + 0.55 * overshoot)
            }
            host.transform = CGAffineTransform(translationX: tx, y: 0)

        case .ended, .cancelled:
            // Momentum projection: decide from where the flick is going,
            // not only where the finger lifted (Apple §6).
            let projected = translation.x + (velocity.x / 1000) * 0.998 / (1 - 0.998) * 0.12
            let dx = abs(velocity.x) > 280 ? projected : translation.x
            let threshold = min(56, width * 0.18)
            var next = emojiCategoryIndex
            if dx <= -threshold, emojiCategoryIndex < emojiPack.count - 1 {
                next = emojiCategoryIndex + 1
            } else if dx >= threshold, emojiCategoryIndex > 0 {
                next = emojiCategoryIndex - 1
            }

            let transitionID = emojiTransitionGeneration
            let finish = { [weak self] in
                guard let self,
                      self.emojiTransitionGeneration == transitionID,
                      self.page == .emoji,
                      self.emojiPager === host else { return }
                self.emojiSwipeSnapshot?.removeFromSuperview()
                self.emojiSwipeSnapshot = nil
                self.emojiCollection?.isScrollEnabled = true
            }

            if next != emojiCategoryIndex {
                // Full-width exit, then enter from the opposite side (one reload only).
                // Velocity handoff: entry spring starts at the finger's speed (§5).
                let outX: CGFloat = dx < 0 ? -width : width
                let reduceMotion = UIAccessibility.isReduceMotionEnabled
                let handoff = min(max(abs(velocity.x) / max(width, 1), 0.35), 2.0)
                UIView.animate(withDuration: reduceMotion ? 0.01 : 0.16, delay: 0,
                               options: [.curveEaseIn, .beginFromCurrentState, .allowUserInteraction]) {
                    host.transform = CGAffineTransform(translationX: outX, y: 0)
                } completion: { [weak self] _ in
                    guard let self,
                          self.emojiTransitionGeneration == transitionID,
                          self.page == .emoji,
                          self.emojiPager === host else { return }
                    self.emojiCategoryIndex = next
                    self.refreshTabs()
                    self.emojiCollection?.setContentOffset(.zero, animated: false)
                    self.emojiCollection?.collectionViewLayout.invalidateLayout()
                    self.emojiCollection?.reloadData()
                    self.emojiSwipeSnapshot?.removeFromSuperview()
                    self.emojiSwipeSnapshot = nil
                    host.transform = CGAffineTransform(translationX: reduceMotion ? 0 : -outX, y: 0)
                    UIView.animate(withDuration: reduceMotion ? 0.15 : 0.22, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: handoff, options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction]) {
                        host.transform = .identity
                    } completion: { [weak self] _ in
                        guard let self,
                              self.emojiTransitionGeneration == transitionID,
                              self.page == .emoji,
                              self.emojiPager === host else { return }
                        self.emojiCollection?.isScrollEnabled = true
                        self.tapHaptic(.action)
                        if self.emojiPack.indices.contains(next) {
                            UIAccessibility.post(notification: .announcement, argument: self.emojiPack[next].icon)
                        }
                    }
                }
            } else {
                UIView.animate(withDuration: 0.2, delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: min(max(abs(velocity.x) / max(width, 1), 0.4), 2.0), options: [.beginFromCurrentState, .allowUserInteraction]) {
                    host.transform = .identity
                } completion: { _ in
                    finish()
                }
            }

        default:
            break
        }
    }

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
        bar.backgroundColor = palette.key
        paintGlassSurface(bar)
        bar.isOpaque = true
        bar.layer.cornerRadius = 12
        bar.layer.cornerCurve = .continuous
        bar.layer.borderWidth = 1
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
