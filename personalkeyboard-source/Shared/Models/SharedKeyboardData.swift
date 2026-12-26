import Foundation

/// Shared keys + defaults used by ContainerApp and KeyboardExtension.
/// Added from connectors review (Context7 / Exa / Firecrawl) — single source of truth.
/// Wire this file into both targets in project.yml when ready.
enum SharedKeyboardData {
    static let appGroup = "group.Mark1"
    /// Sideload signing profiles stamp one of group.Mark1…Mark7, and the
    /// app and extension may not receive the same one. Both sides try
    /// every group, Mark1 first, and use whichever containers the
    /// signature actually grants (containerURL != nil).
    static let appGroups: [String] = (1...7).map { "group.Mark\($0)" }

    static func containerURL(for group: String) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }

    /// Groups this process can really reach. A UserDefaults suite alone
    /// proves nothing: without the entitlement it silently becomes an
    /// app-local plist the other side can never see.
    static func accessibleAppGroups() -> [String] {
        appGroups.filter { containerURL(for: $0) != nil }
    }
    static let prefsNotification = "app.personal.PersonalKeyboard.prefs"

    enum PrefKey {
        static let themeId = "naqra.themeId"
        static let soundChoice = "soundChoice"
        static let sounds = "sounds"
        static let showNumberRow = "showNumberRow"
        static let holdDelayMs = "holdDelayMs"
        static let clipboardHistory = "clipboardHistory"
    }

    /// Default long-press delay before popup (ms). User can tune later in Settings.
    static let defaultHoldDelayMs: Double = 320

    static func holdDelaySeconds() -> TimeInterval {
        var ms = defaultHoldDelayMs
        for group in accessibleAppGroups() {
            if let value = UserDefaults(suiteName: group)?.object(forKey: PrefKey.holdDelayMs) as? Double {
                ms = value
                break
            }
        }
        return max(0.20, min(1.50, ms / 1000.0))
    }
}


struct ClipboardHistoryPayload: Codable, Equatable {
    let version: Int
    let items: [String]
}

enum ClipboardHistoryCodec {
    static let currentVersion = 1
    static let maximumItems = 20
    static let maximumItemCharacters = 5_000
    static let maximumTotalCharacters = 50_000

    static func encode(_ items: [String]) -> String? {
        let payload = ClipboardHistoryPayload(version: currentVersion, items: items)
        guard isValid(payload),
              let data = try? JSONEncoder().encode(payload),
              let string = String(data: data, encoding: .utf8),
              decode(string) == items else {
            return nil
        }
        return string
    }

    static func decode(_ string: String) -> [String]? {
        guard let data = string.data(using: .utf8),
              let payload = try? JSONDecoder().decode(ClipboardHistoryPayload.self, from: data),
              isValid(payload) else {
            return nil
        }
        return payload.items
    }

    /// The legacy U+001F format cannot recover a separator already embedded in an item.
    static func decodeLegacy(_ string: String) -> [String] {
        var accepted: [String] = []
        var totalCharacters = 0
        for item in string.split(separator: "\u{1F}").map(String.init) {
            guard !item.isEmpty,
                  item.count <= maximumItemCharacters,
                  accepted.count < maximumItems,
                  totalCharacters + item.count <= maximumTotalCharacters else {
                continue
            }
            accepted.append(item)
            totalCharacters += item.count
        }
        return accepted
    }

    static func looksLikeVersionedJSON(_ string: String) -> Bool {
        string.hasPrefix("{") && string.contains("\"version\"")
    }

    private static func isValid(_ payload: ClipboardHistoryPayload) -> Bool {
        guard payload.version == currentVersion,
              payload.items.count <= maximumItems,
              payload.items.allSatisfy({ !$0.isEmpty && $0.count <= maximumItemCharacters }) else {
            return false
        }
        return payload.items.reduce(0) { $0 + $1.count } <= maximumTotalCharacters
    }
}

actor LatestSelectionGate {
    private var current = UUID()

    func begin() -> UUID? {
        guard !Task.isCancelled else { return nil }
        current = UUID()
        return current
    }

    func isCurrent(_ token: UUID) -> Bool {
        current == token
    }

    func cancel() {
        current = UUID()
    }
}

/// Full-Access hardening: shared preferences are only readable with Full
/// Access, so every value crossing that boundary is validated here. A
/// corrupt or unexpected stored value must fall back to a safe default,
/// never break the keyboard surface.
enum PrefValidation {
    /// Unknown theme ids fall back to auto instead of an arbitrary palette.
    static func sanitizedThemeId(_ raw: String, known: Set<String>) -> String {
        known.contains(raw) ? raw : "auto"
    }

    /// "r,g,b,a" with each component finite and clamped to 0...1.
    /// Returns nil for anything malformed so callers use their default.
    static func clampedColorComponents(_ raw: String) -> [Double]? {
        let parts = raw.split(separator: ",").compactMap { Double($0) }
        guard parts.count == 4, parts.allSatisfy({ $0.isFinite }) else { return nil }
        return parts.map { min(1, max(0, $0)) }
    }

    /// Only a real stored Bool counts; strings/numbers from older or
    /// corrupt writes are treated as unset (caller default applies).
    static func boolValue(_ object: Any?) -> Bool? {
        guard let object else { return nil }
        // NSNumber bridges to Bool in Swift, so a stored 1/"1" would
        // otherwise pass as true. Only a genuine CFBoolean counts.
        guard CFGetTypeID(object as CFTypeRef) == CFBooleanGetTypeID() else { return nil }
        return object as? Bool
    }

    /// Surface identity for rebuild decisions: toggling the number row
    /// must change it exactly once, unrelated prefs must not.
    static func surfaceSignature(theme: String, showNumberRow: Bool) -> String {
        "\(theme)|numbers:\(showNumberRow ? 1 : 0)"
    }

    /// Frequent-emoji list is capped so a bloated stored value cannot
    /// inflate the emoji surface or its memory.
    static func sanitizedFrequent(_ raw: String) -> [String] {
        Array(raw.split(separator: " ").map(String.init)
            .filter { !$0.isEmpty && $0.count <= 16 }
            .prefix(32))
    }
}
