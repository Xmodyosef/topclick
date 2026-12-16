import Foundation

enum ThemeIO {
    /// Must match a group stamped by the Azor profile (group.Mark1…Mark7).
    static let group = "group.Mark1"
    static let themeKey = "naqra.themeId"
    static let notificationName = "app.personal.PersonalKeyboard.prefs"
    static var suite: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    /// Disk copy inside the App Group. UserDefaults caches the suite per process,
    /// so a keyboard that stays alive keeps reading the old theme until it is killed.
    static var themeFileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("naqra-theme-id.txt")
    }

    // In-memory preference cache. Without Full Access the group suite is
    // unreadable and every read fell back to defaults; with it, each read used
    // to pay a CFPreferencesAppSynchronize (IPC/disk) — three per key tap for
    // haptics alone. Reads now hit this cache; refresh() is the only sync
    // point, called on viewWillAppear and on the Darwin prefs notification.
    private static let cacheLock = NSLock()
    private static var stringCache: [String: String?] = [:]
    private static var boolCache: [String: Bool?] = [:]

    static func flushShared() {
        // Validator forbids UserDefaults.synchronize. Preferences sync reloads the
        // group plist; the theme file is the source the keyboard actually trusts.
        CFPreferencesAppSynchronize(group as CFString)
    }

    /// Sync the shared suite once and drop cached values so the next reads
    /// see what the app last wrote.
    static func refresh() {
        flushShared()
        cacheLock.lock()
        stringCache.removeAll()
        boolCache.removeAll()
        cacheLock.unlock()
    }

    static func write(_ key: String, value: Any) {
        set(key, value: value)
        if key == themeKey, let text = value as? String {
            writeThemeFile(text)
        }
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(notificationName as CFString),
            nil, nil, true
        )
    }

    /// Prefer App Group. Writes stay on the suite only (CI forbids standard.set in the extension).
    static func set(_ key: String, value: Any) {
        suite.set(value, forKey: key)
        cacheLock.lock()
        if let text = value as? String { stringCache[key] = text }
        if let flag = value as? Bool { boolCache[key] = flag }
        cacheLock.unlock()
    }

    static func writeThemeFile(_ id: String) {
        guard let url = themeFileURL else { return }
        let stamp = Date().timeIntervalSince1970
        try? Data("\(id)|\(stamp)".utf8).write(to: url, options: .atomic)
    }

    /// Theme file carries "id|epoch". A legacy plain-id file is epoch 0, so a
    /// stale file can never outrank a newer suite write (the "theme never
    /// reaches the keyboard" bug: file-first read a frozen old value forever).
    static func themeFileValue() -> (id: String, epoch: Double)? {
        guard let url = themeFileURL,
              let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let parts = trimmed.split(separator: "|", maxSplits: 1)
        if parts.count == 2, let epoch = Double(parts[1]) {
            return (String(parts[0]), epoch)
        }
        return (trimmed, 0)
    }

    /// Sideload fallback: app dual-writes naqra.themeId to standard when the group is dead.
    static func string(_ key: String) -> String? {
        // Theme is never cached: one tiny file read per appearance/Darwin
        // notice guarantees the keyboard sees the app's latest choice.
        if key == themeKey { return resolvedThemeId() }
        cacheLock.lock()
        if let cached = stringCache[key] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()
        let value = suite.string(forKey: key) ?? UserDefaults.standard.string(forKey: key)
        cacheLock.lock()
        stringCache[key] = value
        cacheLock.unlock()
        return value
    }

    /// Newest writer wins between the theme file and the suite value,
    /// compared by the epoch both sides stamp on apply.
    static func resolvedThemeId() -> String? {
        let file = themeFileValue()
        let suiteId = suite.string(forKey: themeKey)
        let suiteEpoch = suite.double(forKey: "themeAppliedAt")
        if let file, file.epoch >= suiteEpoch { return file.id }
        if let suiteId { return suiteId }
        return file?.id
    }

    static func bool(_ key: String) -> Bool? {
        cacheLock.lock()
        if let cached = boolCache[key] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()
        let value: Bool?
        if suite.object(forKey: key) != nil {
            value = suite.bool(forKey: key)
        } else if UserDefaults.standard.object(forKey: key) != nil {
            value = UserDefaults.standard.bool(forKey: key)
        } else {
            value = nil
        }
        cacheLock.lock()
        boolCache[key] = value
        cacheLock.unlock()
        return value
    }
}

enum TimeTheme {
    static func isMorning() -> Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 6 && hour < 18
    }

    static func preferredThemeId() -> String {
        isMorning() ? "morning" : "obsidian"
    }
}
