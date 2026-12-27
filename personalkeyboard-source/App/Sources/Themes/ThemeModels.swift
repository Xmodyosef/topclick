import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - Theme catalog

struct ThemeSwatch: Identifiable {
    let id: String
    let title: String
    let key: Color
    let ink: Color
    let accent: Color
    var background: Color? = nil
    var backgroundEnd: Color? = nil
    var keyTop: Color? = nil
}

struct ThemeGroup: Identifiable {
    let id: String
    let title: String
    let themes: [ThemeSwatch]
}

enum ThemeCatalog {
    static let all: [ThemeSwatch] = {
        // Owner order 2026-12-27: fewer themes, beautiful and calm.
        // 48 displayed -> 10 (plus custom in settings). Removed saved ids
        // fall back safely in ThemeStore.themeID / NaqraPalette.normalize.
        let order = [
            "auto", "morning", "m5", "m9", "rose",
            "obsidian", "ocean", "mint", "lavender", "mono"
        ]
        return order.compactMap { make($0) }
    }()
    static let groups: [ThemeGroup] = [
        .init(id: "calm-light", title: "هادئ فاتح", themes: selected([
            "auto", "morning", "m5", "m9"
        ])),
        .init(id: "calm-dark", title: "هادئ ليلي", themes: selected([
            "rose", "obsidian", "ocean", "mint", "lavender", "mono"
        ]))
    ]

    static func swatch(for id: String) -> ThemeSwatch {
        let resolvedID = id == "auto" ? TimeTheme.preferredThemeId() : id
        return all.first(where: { $0.id == resolvedID })
            ?? all.first(where: { $0.id == "obsidian" })
            ?? make("obsidian")!
    }

    private static func make(_ id: String) -> ThemeSwatch? {
        guard let spec = SharedThemeCatalog.spec(id) else { return nil }
        let r = spec.red, g = spec.green, b = spec.blue, dark = spec.dark
        let key = Color(red: r, green: g, blue: b)
        let ink: Color = dark
            ? Color(red: min(1, r + 0.75), green: min(1, g + 0.75), blue: min(1, b + 0.78))
            : Color(red: max(0, r - 0.55), green: max(0, g - 0.55), blue: max(0, b - 0.50))
        let accent: Color = dark
            ? Color(red: min(1, r + 0.35), green: min(1, g + 0.25), blue: min(1, b + 0.15))
            : Color(red: max(0.2, r - 0.25), green: max(0.15, g - 0.30), blue: max(0.1, b - 0.20))
        // Real palette from the shared catalog when present, so the preview
        // is exactly what the keyboard paints.
        func hexColor(_ value: String?) -> Color? {
            guard let value, value.count == 6, let v = UInt64(value, radix: 16) else { return nil }
            return Color(red: Double((v >> 16) & 0xFF) / 255,
                         green: Double((v >> 8) & 0xFF) / 255,
                         blue: Double(v & 0xFF) / 255)
        }
        // Legacy preview = exact legacyPalette formulas (background delta,
        // proportional gradient lift, accent, ink) so preview == keyboard.
        if spec.legacy {
            let delta = dark ? 0.05 : 0.08
            let lift = dark ? 0.12 : 0.35
            let bg = Color(red: max(0, r - delta), green: max(0, g - delta), blue: max(0, b - delta))
            let bgEnd = Color(red: min(1, max(0, r - delta) + 0.04),
                              green: min(1, max(0, g - delta) + 0.04),
                              blue: min(1, max(0, b - delta) + 0.05))
            let top = Color(red: r + (1 - r) * lift, green: g + (1 - g) * lift, blue: b + (1 - b) * lift)
            let legacyAccent: Color = dark
                ? Color(red: min(1, r + 0.35), green: min(1, g + 0.30), blue: min(1, b + 0.40))
                : accent
            let legacyInk: Color = dark ? Color(white: 0.96) : ink
            return ThemeSwatch(id: id, title: spec.title, key: key, ink: legacyInk,
                               accent: legacyAccent, background: bg, backgroundEnd: bgEnd, keyTop: top)
        }
        return ThemeSwatch(
            id: id,
            title: spec.title,
            key: key,
            ink: hexColor(spec.text) ?? ink,
            accent: hexColor(spec.accent) ?? accent,
            background: hexColor(spec.bg),
            backgroundEnd: hexColor(spec.bgEnd),
            keyTop: hexColor(spec.keyTop)
        )
    }

    private static func selected(_ ids: [String]) -> [ThemeSwatch] {
        ids.compactMap { id in all.first(where: { $0.id == id }) }
    }
}


enum TimeTheme {
    static func isMorning(at date: Date = Date()) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        return hour >= 6 && hour < 18
    }

    static func preferredThemeId() -> String { isMorning() ? "morning" : "obsidian" }
}

// MARK: - Shared preferences

enum ThemeStore {
    static let suiteName = SharedKeyboardData.appGroup
    static let notificationName = "app.personal.PersonalKeyboard.prefs"
    /// Every group container this signature actually grants, Mark1 first.
    static var accessibleGroups: [String] { SharedKeyboardData.accessibleAppGroups() }
    static var suite: UserDefaults {
        accessibleGroups.first.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    static func write(_ key: String, value: Any) {
        // Write to every reachable group container (the extension may be
        // stamped with a different MarkN), then standard as app-local copy.
        for group in accessibleGroups {
            UserDefaults(suiteName: group)?.set(value, forKey: key)
        }
        UserDefaults.standard.set(value, forKey: key)
        // UserDefaults keeps a per-process cache. The file is what a live keyboard reads
        // on the next open, without killing the extension or toggling Full Access.
        if key == "naqra.themeId", let text = value as? String {
            // Timestamped so the keyboard can tell a fresh choice from a
            // stale file and never let the old value win.
            let stamp = Date().timeIntervalSince1970
            for group in accessibleGroups {
                guard let url = SharedKeyboardData.containerURL(for: group) else { continue }
                try? Data("\(text)|\(stamp)".utf8).write(to: url.appendingPathComponent("naqra-theme-id.txt"), options: .atomic)
            }
        }
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(notificationName as CFString),
            nil, nil, true
        )
    }

    static func string(_ key: String) -> String? {
        for group in accessibleGroups {
            if let value = UserDefaults(suiteName: group)?.string(forKey: key) { return value }
        }
        return UserDefaults.standard.string(forKey: key)
    }

    static var themeID: String {
        let raw = string("naqra.themeId") ?? "auto"
        let legacy: [String: String] = [
            "charcoal": "dark", "smoke": "dark", "catppuccin_frappe": "dark", "catppuccin_macchiato": "dark",
            "teal": "ocean", "midnight": "cobalt", "midnight_gold": "cobalt", "neon_nights": "cobalt", "tron": "cobalt",
            "snow": "light", "minimal_light": "light", "catppuccin_latte": "light", "matcha": "m7",
            "cotton_candy": "m12", "candy_shop": "m12", "cherry": "e5", "cocoa": "e5",
            "neon": "forest", "catppuccin_mocha": "e2", "dracula": "violet"
        ]
        let resolved = legacy[raw] ?? raw
        let kept: Set<String> = ["auto", "morning", "m5", "m9", "rose",
                                 "obsidian", "ocean", "mint", "lavender", "mono", "custom"]
        if kept.contains(resolved) { return resolved }
        // Removed theme saved earlier: nearest calm kept theme, never crash.
        switch resolved {
        case "light", "nord", "glass", "m1", "m2", "m3", "m4", "m6", "m13", "m14", "m18": return "morning"
        case "m7", "m8", "m17", "m20", "forest", "matrix", "aurora": return "mint"
        case "m10", "cobalt", "dark", "evening", "e1", "e2", "e3", "e4", "e9", "e10", "e15", "e16": return "ocean"
        case "m11", "violet", "e5", "e13", "e19": return "lavender"
        case "m12", "m19", "orchid", "hailey", "e6", "e14", "e20", "sunset": return "rose"
        case "m15", "m16", "ember", "e7", "e8", "e11", "e12", "e17", "e18": return "mono"
        default: return "auto"
        }
    }

    static func bool(_ key: String) -> Bool? {
        // Strict like the extension: a Bool stored as text/number is
        // corrupt, not true; caller default applies instead.
        for group in accessibleGroups {
            if let defaults = UserDefaults(suiteName: group),
               let flag = PrefValidation.boolValue(defaults.object(forKey: key)) {
                return flag
            }
        }
        return PrefValidation.boolValue(UserDefaults.standard.object(forKey: key))
    }

    static var groupAlive: Bool { !accessibleGroups.isEmpty }

    /// Read-back proof that a theme choice actually landed where the
    /// keyboard can see it (group file or suite), not only in app-local
    /// standard defaults the extension can never read.
    static func themeDeliveryCheck(_ id: String) -> (delivered: Bool, detail: String) {
        let groups = accessibleGroups
        guard !groups.isEmpty else {
            return (false, "لا مجموعة متاحة في هذا التوقيع (جرّبنا group.Mark1 إلى group.Mark7) — الثيم لن يصل اللوحة. أعد التوقيع بملف يحمل App Group من Mark1 إلى Mark7 وفعّل الوصول الكامل للوحة.")
        }
        var deliveredGroups: [String] = []
        for group in groups {
            let suiteRead = UserDefaults(suiteName: group)?.string(forKey: "naqra.themeId")
            var fileRead: String?
            if let url = SharedKeyboardData.containerURL(for: group),
               let data = try? Data(contentsOf: url.appendingPathComponent("naqra-theme-id.txt")),
               let text = String(data: data, encoding: .utf8) {
                fileRead = text.split(separator: "|").first.map(String.init)
            }
            if suiteRead == id || fileRead == id { deliveredGroups.append(group) }
        }
        let ok = !deliveredGroups.isEmpty
        return (ok, ok
            ? "وصل الثيم «\(id)» لمجموعة \(deliveredGroups.joined(separator: "، ")) — افتح اللوحة وسيظهر فوراً (يلزم الوصول الكامل)."
            : "كُتب «\(id)» لكن القراءة الراجعة من \(groups.joined(separator: "، ")) مختلفة — أعد المحاولة أو أعد التوقيع.")
    }

    static func clearClipboardHistory() { write("clipboardHistory", value: "") }
}
