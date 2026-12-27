import SwiftUI
import Translation
import UIKit
import AudioToolbox

struct NaqraPalette {
    var background: UIColor
    var key: UIColor
    var text: UIColor
    var accent: UIColor
    var blurDark: Bool
    // Obsidian glass extras; nil for every other theme (unchanged rendering).
    var keyGradientTop: UIColor? = nil
    var backgroundGradientEnd: UIColor? = nil
    var border: UIColor? = nil

    static var order: [String] { SharedThemeCatalog.order }
    static var titles: [String: String] { SharedThemeCatalog.titles }

    static func current() -> NaqraPalette {
        let raw = ThemeIO.string("naqra.themeId") ?? "auto"
        let id = normalizeThemeId(raw)
        if id == "custom" { return comfortable(solid(customPalette())) }
        if id == "auto" { return comfortable(preset(TimeTheme.preferredThemeId())) }
        // Owner order 2026-12-27: every theme light paint, beautiful and
        // easy on the eyes. Normalize all presets to opaque solid colors
        // with comfortable contrast; identity hues stay, heavy layers go.
        return comfortable(preset(id))
    }

    static func solid(_ p: NaqraPalette) -> NaqraPalette {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard p.key.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return .init(background: p.background.withAlphaComponent(1), key: p.key.withAlphaComponent(1), text: p.text, accent: p.accent, blurDark: p.blurDark)
        }
        // Background slightly darker than keys so rows don't blend into white slabs.
        let bgShift: CGFloat = p.blurDark ? 0.06 : 0.12
        let background = UIColor(
            red: max(0, r - bgShift),
            green: max(0, g - bgShift),
            blue: max(0, b - bgShift),
            alpha: 1
        )
        // Keys fully opaque and a touch lifted on light themes for separation.
        let keyLift: CGFloat = p.blurDark ? 0 : 0.03
        let key = UIColor(
            red: min(1, r + keyLift),
            green: min(1, g + keyLift),
            blue: min(1, b + keyLift),
            alpha: 1
        )
        return .init(background: background, key: key, text: p.text, accent: p.accent, blurDark: p.blurDark)
    }

    /// Light, eye-comfortable normalization for every theme/surface:
    /// opaque background/key, background derived when a preset was clear,
    /// soft border, readable ink (contrast >= 4.5 or best of white/black),
    /// no per-key gradient identity. One background gradient may remain.
    static func comfortable(_ p: NaqraPalette) -> NaqraPalette {
        func rgb(_ c: UIColor) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            return (r, g, b, a)
        }
        func shift(_ c: UIColor, _ d: CGFloat) -> UIColor {
            let (r, g, b, _) = rgb(c)
            return UIColor(red: min(1, max(0, r + d)), green: min(1, max(0, g + d)),
                           blue: min(1, max(0, b + d)), alpha: 1)
        }
        func lum(_ c: UIColor) -> CGFloat {
            let (r, g, b, _) = rgb(c)
            func f(_ x: CGFloat) -> CGFloat { x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
            return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
        }
        func contrast(_ a: UIColor, _ b: UIColor) -> CGFloat {
            let (la, lb) = (lum(a), lum(b))
            return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
        }
        let key = p.key.withAlphaComponent(1)
        let background: UIColor
        if rgb(p.background).3 < 0.05 {
            background = shift(key, p.blurDark ? -0.055 : -0.085)
        } else {
            background = p.background.withAlphaComponent(1)
        }
        var text = p.text.withAlphaComponent(1)
        if contrast(text, key) < 4.5 {
            text = contrast(.white, key) >= contrast(.black, key) ? .white : .black
        }
        let borderBase = p.border ?? (p.blurDark ? UIColor.white : UIColor.black)
        return .init(background: background, key: key, text: text,
                     accent: p.accent.withAlphaComponent(1), blurDark: p.blurDark,
                     keyGradientTop: nil,
                     backgroundGradientEnd: p.backgroundGradientEnd?.withAlphaComponent(1),
                     border: borderBase.withAlphaComponent(p.blurDark ? 0.20 : 0.16))
    }

static func customPalette() -> NaqraPalette {
        let key = storedColor("customKey") ?? UIColor(white: 1.0, alpha: 0.16)
        let text = storedColor("customText") ?? UIColor(white: 0.96, alpha: 1)
        let accent = storedColor("customAccent") ?? UIColor(red: 0.55, green: 0.62, blue: 0.70, alpha: 1)
        let dark = storedBool("customBlurDark") ?? true
        return .init(background: .clear, key: key, text: text, accent: accent, blurDark: dark)
    }

    static func storedColor(_ key: String) -> UIColor? {
        guard let raw = ThemeIO.string(key),
              let p = PrefValidation.clampedColorComponents(raw) else { return nil }
        return UIColor(red: CGFloat(p[0]), green: CGFloat(p[1]), blue: CGFloat(p[2]), alpha: CGFloat(p[3]))
    }

    static func storedBool(_ key: String) -> Bool? { ThemeIO.bool(key) }
    static func saveColor(_ color: UIColor, key: String) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        ThemeIO.write(key, value: "\(r),\(g),\(b),\(a)")
    }
    static func saveTheme(_ id: String) { ThemeIO.write("naqra.themeId", value: id) }
    static func normalizeThemeId(_ raw: String) -> String {
        // Fewer calm themes (owner 2026-12-27): kept ids pass through,
        // removed/legacy saved ids fall to the nearest calm kept theme.
        let kept: Set<String> = ["auto", "morning", "m5", "m9", "rose",
                                 "obsidian", "ocean", "mint", "lavender", "mono", "custom"]
        if kept.contains(raw) { return raw }
        switch raw {
        case "light", "nord", "glass", "snow", "minimal_light", "catppuccin_latte",
             "m1", "m2", "m3", "m4", "m6", "m13", "m14", "m18": return "morning"
        case "m7", "m8", "m17", "m20", "forest", "matrix", "aurora", "matcha", "neon": return "mint"
        case "m10", "cobalt", "dark", "evening", "charcoal", "smoke", "teal",
             "midnight", "midnight_gold", "neon_nights", "tron", "cobalt_night",
             "e1", "e2", "e3", "e4", "e9", "e10", "e15", "e16",
             "catppuccin_frappe", "catppuccin_macchiato", "catppuccin_mocha": return "ocean"
        case "m11", "violet", "dracula", "e5", "e13", "e19": return "lavender"
        case "m12", "m19", "orchid", "hailey", "e6", "e14", "e20", "sunset",
             "cotton_candy", "candy_shop", "cherry", "cocoa": return "rose"
        case "m15", "m16", "ember", "e7", "e8", "e11", "e12", "e17", "e18": return "mono"
        default: return "auto"
        }
    }
    static func saveBool(_ value: Bool, key: String) { ThemeIO.write(key, value: value) }
    static func luminance(_ color: UIColor) -> CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }
    static func relatedAccent(_ color: UIColor, dark: Bool) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if color.getHue(&h, saturation: &s, brightness: &b, alpha: &a) {
            let ns = min(0.55, max(0.18, s * 0.75))
            let nb = dark ? min(0.86, max(0.55, b + 0.28)) : min(0.62, max(0.38, b * 0.72))
            return UIColor(hue: h, saturation: ns, brightness: nb, alpha: 1)
        }
        return dark ? UIColor(red: 0.55, green: 0.62, blue: 0.70, alpha: 1) : UIColor(red: 0.42, green: 0.58, blue: 0.74, alpha: 1)
    }
}


extension NaqraPalette {
    /// Optional per-control colors (#3). When unset, all special keys share `accent` (#1).
    enum SpecialKey: String, CaseIterable {
        case shift, language, enter, delete, emoji, symbols, period
    }

    func color(for special: SpecialKey) -> UIColor {
        if let custom = NaqraPalette.storedColor("specialKey.\(special.rawValue)") {
            return custom
        }
        return accent
    }
}
