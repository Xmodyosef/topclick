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
        // Light paint (owner order 2026-12-27): solid keys in every theme.
        // Device measurements showed surface/remount/rebuild all jump ~25 MiB
        // with per-key gradient+shadow layers under Full Access, alternating
        // with language direction. No CAGradientLayer, no shadow, opaque keys;
        // the single surface background gradient stays. Colors/positions same.
        let increaseContrast = UIAccessibility.isDarkerSystemColorsEnabled
        let mainSix: Set<KeyChrome> = [.danger, .enter, .period, .emoji, .language, .symbols]
        let actionInk = contrast(palette.accent, bg) >= 4.5 ? palette.accent : palette.text
        b.backgroundColor = bg
        let ink = mainSix.contains(chrome) ? fg
            : (isAction || (chrome == .control && b.image(for: .normal) != nil) ? actionInk : fg)
        b.setTitleColor(ink, for: .normal)
        if let attributed = b.attributedTitle(for: .normal), attributed.length > 0 {
            let reinked = NSMutableAttributedString(attributedString: attributed)
            reinked.addAttribute(.foregroundColor, value: ink,
                                 range: NSRange(location: 0, length: reinked.length))
            b.setAttributedTitle(reinked, for: .normal)
        }
        b.tintColor = ink
        if let key = b as? KeyButton, let name = key.naqraSymbol {
            let symbol = (UIImage(systemName: name, withConfiguration: iconConfig)
                ?? UIImage(systemName: fallbackSymbol(name), withConfiguration: iconConfig))?
                .withRenderingMode(.alwaysTemplate)
            b.setImage(symbol, for: .normal)
            b.imageView?.tintColor = ink
            b.imageView?.alpha = 1
        }
        b.layer.cornerRadius = palette.keyGradientTop != nil ? 10 : 8
        b.layer.cornerCurve = .continuous
        b.layer.borderWidth = increaseContrast ? 1.0 : 0.5
        b.layer.borderColor = (palette.border ?? UIColor.white.withAlphaComponent(0.14)).cgColor
        b.layer.sublayers?.first(where: { $0.name == "naqra.glass" })?.removeFromSuperlayer()
        b.layer.shadowOpacity = 0
        b.layer.shadowPath = nil
        b.clipsToBounds = true
        b.isOpaque = true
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
        // Light paint: solid panel, no gradient layer, no shadow.
        v.backgroundColor = palette.key
        v.layer.sublayers?.first(where: { $0.name == "naqra.glass" })?.removeFromSuperlayer()
        v.layer.cornerRadius = corner
        v.layer.cornerCurve = .continuous
        v.layer.borderWidth = 0.5
        v.layer.borderColor = (palette.border ?? UIColor.white.withAlphaComponent(0.14)).cgColor
        v.layer.shadowOpacity = 0
        v.layer.shadowPath = nil
        v.clipsToBounds = true
        v.isOpaque = true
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
