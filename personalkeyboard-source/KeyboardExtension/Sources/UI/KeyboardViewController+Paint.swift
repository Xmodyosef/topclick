import UIKit

// MARK: - KeyboardViewController + Paint
extension KeyboardViewController {
    func paint(_ b: UIButton, chrome: KeyChrome = .letter, emphasized: Bool = false) {
        // Action keys + emoji take accent/special colors from the app ColorPicker.
        let action: Set<KeyChrome> = [.shift, .language, .symbols, .enter, .danger, .period, .emoji]
        let isAction = action.contains(chrome)
        let bg: UIColor
        let fg: UIColor
        if chrome == .letter {
            bg = palette.key.withAlphaComponent(1)
            fg = palette.text
        } else if chrome == .control {
            bg = mix(palette.key, palette.background, t: 0.28)
            fg = palette.text.withAlphaComponent(0.92)
        } else if isAction {
            let special: NaqraPalette.SpecialKey
            switch chrome {
            case .shift: special = .shift
            case .language: special = .language
            case .enter: special = .enter
            case .danger: special = .delete
            case .symbols: special = .symbols
            case .period: special = .period
            case .emoji: special = .emoji
            default: special = .symbols
            }
            // The six main keys (delete, enter, period, emoji, language,
            // symbols) carry the theme accent as their fill in every theme,
            // so they stand apart from letter keys at a glance. Shift keeps
            // the quieter key surface. Glyph ink is whichever of white/black
            // reads better on that fill — never accent-on-accent.
            let mainSix: Set<KeyChrome> = [.danger, .enter, .period, .emoji, .language, .symbols]
            if mainSix.contains(chrome) {
                let fill = palette.color(for: special)
                bg = mix(fill, palette.key, t: 0.15)
                fg = contrast(.white, bg) >= contrast(.black, bg) ? .white : .black
            } else {
                bg = mix(palette.key, palette.background, t: 0.28)
                fg = palette.text
            }
        } else {
            bg = palette.key
            fg = palette.text
        }
        // Reduce Transparency: solid keys, no glass gradient (Apple §14).
        let glass = palette.keyGradientTop != nil && !UIAccessibility.isReduceTransparencyEnabled
        let increaseContrast = UIAccessibility.isDarkerSystemColorsEnabled
        // Accent glyph only when it actually reads on this key; some legacy
        // accents are pale, then the text color carries the icon.
        let actionInk = contrast(palette.accent, bg) >= 4.5 ? palette.accent : palette.text // 2.4 left toolbar icons invisible on dark legacy themes
        let mainSix: Set<KeyChrome> = [.danger, .enter, .period, .emoji, .language, .symbols]
        b.backgroundColor = bg
        // Main six: ink chosen against the accent fill. Shift/control icons:
        // accent glyph when it reads, else text color. Letters: text color.
        let ink = mainSix.contains(chrome) ? fg
            : (isAction || (chrome == .control && b.image(for: .normal) != nil) ? actionInk : fg)
        b.setTitleColor(ink, for: .normal)
        // Attributed titles (symbol optical sizing, ؟+#) carry their own
        // color attribute; re-ink them here or a theme change leaves the
        // glyph in the previous theme's color.
        if let attributed = b.attributedTitle(for: .normal), attributed.length > 0 {
            let reinked = NSMutableAttributedString(attributedString: attributed)
            reinked.addAttribute(.foregroundColor, value: ink,
                                 range: NSRange(location: 0, length: reinked.length))
            b.setAttributedTitle(reinked, for: .normal)
        }
        b.tintColor = ink
        // Self-healing icon: template image re-set with the ink every paint,
        // so a kept-chrome button can never sit with a lost/invisible glyph.
        if let key = b as? KeyButton, let name = key.naqraSymbol {
            let symbol = (UIImage(systemName: name, withConfiguration: iconConfig)
                ?? UIImage(systemName: fallbackSymbol(name), withConfiguration: iconConfig))?
                .withRenderingMode(.alwaysTemplate)
            b.setImage(symbol, for: .normal)
            b.imageView?.tintColor = ink
            b.imageView?.alpha = 1
        }
        b.layer.cornerRadius = glass ? 10 : 8
        b.layer.cornerCurve = .continuous
        b.layer.borderWidth = isAction ? 1.0 : (palette.blurDark ? 0.5 : 0.8)
        b.layer.borderColor = (isAction
            ? UIColor.white.withAlphaComponent(0.28)
            : (palette.blurDark ? UIColor.white.withAlphaComponent(0.16) : UIColor.black.withAlphaComponent(0.12))
        ).cgColor
        if glass {
            // Obsidian: one reused gradient layer per key + soft shadow with explicit path.
            let grad: CAGradientLayer
            if let existing = b.layer.sublayers?.first(where: { $0.name == "naqra.glass" }) as? CAGradientLayer {
                grad = existing
            } else {
                grad = CAGradientLayer()
                grad.name = "naqra.glass"
                b.layer.insertSublayer(grad, at: 0)
            }
            let mainSix: Set<KeyChrome> = [.danger, .enter, .period, .emoji, .language, .symbols]
            let top = mainSix.contains(chrome)
                ? mix(bg, .white, t: 0.28)
                : (chrome == .letter ? palette.keyGradientTop! : mix(palette.keyGradientTop!, palette.background, t: 0.35))
            grad.colors = [top.cgColor, bg.cgColor]
            grad.startPoint = CGPoint(x: 0.5, y: 0)
            grad.endPoint = CGPoint(x: 0.5, y: 1)
            grad.cornerRadius = 10
            grad.cornerCurve = .continuous
            grad.frame = b.bounds
            b.layer.borderColor = (palette.border ?? UIColor.white.withAlphaComponent(0.14)).cgColor
            b.layer.borderWidth = increaseContrast ? 1.0 : 0.5
            b.layer.shadowColor = UIColor.black.cgColor
            b.layer.shadowOpacity = palette.blurDark ? 0.45 : 0.22
            b.layer.shadowOffset = CGSize(width: 0, height: 2)
            b.layer.shadowRadius = 4
            b.layer.shadowPath = UIBezierPath(roundedRect: b.bounds, cornerRadius: 10).cgPath
            b.clipsToBounds = false
            b.isOpaque = false
            // Glass stays behind the glyph: opaque gradient must never cover it.
            if let imageView = b.imageView { b.bringSubviewToFront(imageView) }
            if let titleLabel = b.titleLabel { b.bringSubviewToFront(titleLabel) }
        } else {
            b.layer.sublayers?.first(where: { $0.name == "naqra.glass" })?.removeFromSuperlayer()
            b.layer.shadowOpacity = 0
            b.clipsToBounds = true
            b.isOpaque = true
        }
        b.isAccessibilityElement = true
        b.accessibilityTraits = .button
        if (b.accessibilityLabel == nil || b.accessibilityLabel?.isEmpty == true),
           let title = b.title(for: .normal), !title.isEmpty {
            b.accessibilityLabel = title
        }
        _ = emphasized
    }

    /// Re-assert every stored icon in a subtree (kept toolbar/bottom chrome
    /// survives page swaps; its glyphs must survive with it).
    func refreshChromeIcons(in root: UIView) {
        if let key = root as? KeyButton, key.naqraSymbol != nil {
            paint(key, chrome: key.naqraChrome ?? .control)
        }
        for sub in root.subviews { refreshChromeIcons(in: sub) }
    }

    /// Glass treatment for non-key surfaces (clipboard panel, hold bar,
    /// skin-tone bar). No-op unless the palette carries gradient fields.
    func paintGlassSurface(_ v: UIView, corner: CGFloat = 12) {
        guard let top = palette.keyGradientTop,
              !UIAccessibility.isReduceTransparencyEnabled else { return }
        let grad: CAGradientLayer
        if let existing = v.layer.sublayers?.first(where: { $0.name == "naqra.glass" }) as? CAGradientLayer {
            grad = existing
        } else {
            grad = CAGradientLayer()
            grad.name = "naqra.glass"
            v.layer.insertSublayer(grad, at: 0)
        }
        grad.colors = [top.cgColor, palette.key.cgColor]
        grad.startPoint = CGPoint(x: 0.5, y: 0)
        grad.endPoint = CGPoint(x: 0.5, y: 1)
        grad.cornerRadius = corner
        grad.cornerCurve = .continuous
        grad.frame = v.bounds
        v.layer.cornerRadius = corner
        v.layer.cornerCurve = .continuous
        v.layer.borderWidth = 0.5
        v.layer.borderColor = (palette.border ?? UIColor.white.withAlphaComponent(0.14)).cgColor
        v.layer.shadowColor = UIColor.black.cgColor
        v.layer.shadowOpacity = 0.45
        v.layer.shadowOffset = CGSize(width: 0, height: 2)
        v.layer.shadowRadius = 4
    }

    /// Keep obsidian gradient/shadow geometry matched to laid-out bounds.
    func syncGlassLayers(in root: UIView) {
        if let grad = root.layer.sublayers?.first(where: { $0.name == "naqra.glass" || $0.name == "naqra.bg" }) {
            grad.frame = root.bounds
            if root is UIButton {
                root.layer.shadowPath = UIBezierPath(roundedRect: root.bounds, cornerRadius: 10).cgPath
            }
        }
        for sub in root.subviews { syncGlassLayers(in: sub) }
    }

    func contrast(_ a: UIColor, _ b: UIColor) -> CGFloat {
        func lum(_ c: UIColor) -> CGFloat {
            var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0, al: CGFloat = 0
            c.getRed(&r, green: &g, blue: &bl, alpha: &al)
            func f(_ x: CGFloat) -> CGFloat { x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
            return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(bl)
        }
        let la = lum(a), lb = lum(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// Linear mix of two colors (t = amount of `b`).
    func mix(_ a: UIColor, _ b: UIColor, t: CGFloat) -> UIColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        let u = min(1, max(0, t))
        return UIColor(
            red: ar * (1 - u) + br * u,
            green: ag * (1 - u) + bg * u,
            blue: ab * (1 - u) + bb * u,
            alpha: 1
        )
    }

    func iconKey(_ name: String, _ a: Selector, chrome: KeyChrome = .control) -> UIButton {
        let b = KeyButton(type: .system)
        let symbol = UIImage(systemName: name, withConfiguration: iconConfig)
            ?? UIImage(systemName: fallbackSymbol(name), withConfiguration: iconConfig)
        b.setImage(symbol, for: .normal)
        let resolved: KeyChrome
        if name.contains("shift") {
            resolved = .shift
        } else if name == "return" || name.contains("arrow.down") {
            resolved = .enter
        } else if name.contains("delete") {
            resolved = .danger
        } else {
            resolved = chrome
        }
        b.naqraSymbol = name
        b.naqraChrome = resolved
        paint(b, chrome: resolved, emphasized: name.contains("shift.fill") && isShifted)
        b.addTarget(self, action: a, for: .touchUpInside)
        return b
    }
}
