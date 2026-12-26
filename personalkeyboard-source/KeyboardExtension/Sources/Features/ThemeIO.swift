import Foundation

enum ThemeIO {
    /// Sideload profiles stamp one of group.Mark1…Mark7, possibly a
    /// different one for the app than for this extension. Try them all,
    /// Mark1 first, and use every container the signature really grants.
    static let group = SharedKeyboardData.appGroup
    static let themeKey = "naqra.themeId"
    static let notificationName = "app.personal.PersonalKeyboard.prefs"
    /// Entitlement reachability cannot change while the extension process
    /// lives (toggling Full Access restarts it), so resolve the groups
    /// once instead of paying containerURL IPC on every preference read.
    static let accessibleGroups: [String] = SharedKeyboardData.accessibleAppGroups()
    static var suite: UserDefaults {
        accessibleGroups.first.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    /// Disk copy inside each reachable App Group container. UserDefaults
    /// caches the suite per process, so a keyboard that stays alive keeps
    /// reading the old theme until it is killed.
    static func themeFileURL(for group: String) -> URL? {
        SharedKeyboardData.containerURL(for: group)?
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
        for name in accessibleGroups {
            CFPreferencesAppSynchronize(name as CFString)
        }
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

    /// Prefer App Group. Writes stay on the suites only (CI forbids standard.set in the extension).
    static func set(_ key: String, value: Any) {
        for name in accessibleGroups {
            UserDefaults(suiteName: name)?.set(value, forKey: key)
        }
        cacheLock.lock()
        if let text = value as? String { stringCache[key] = text }
        if let flag = PrefValidation.boolValue(value) { boolCache[key] = flag }
        cacheLock.unlock()
    }

    static func writeThemeFile(_ id: String) {
        let stamp = Date().timeIntervalSince1970
        for name in accessibleGroups {
            guard let url = themeFileURL(for: name) else { continue }
            try? Data("\(id)|\(stamp)".utf8).write(to: url, options: .atomic)
        }
    }

    /// Theme file carries "id|epoch". A legacy plain-id file is epoch 0, so a
    /// stale file can never outrank a newer suite write (the "theme never
    /// reaches the keyboard" bug: file-first read a frozen old value forever).
    static func themeFileValue(for group: String) -> (id: String, epoch: Double)? {
        guard let url = themeFileURL(for: group),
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
        var value: String?
        for name in accessibleGroups {
            if let found = UserDefaults(suiteName: name)?.string(forKey: key) { value = found; break }
        }
        if value == nil { value = UserDefaults.standard.string(forKey: key) }
        // A bloated shared value must not inflate the extension.
        if let v = value, v.count > 200_000 { value = nil }
        cacheLock.lock()
        stringCache[key] = value
        cacheLock.unlock()
        return value
    }

    /// Newest writer wins across every reachable group, comparing the
    /// epoch both sides stamp on apply (file and suite per group).
    /// Ties keep the earliest group, so Mark1 stays the reference.
    static func resolvedThemeId() -> String? {
        var best: (id: String, epoch: Double)?
        for name in accessibleGroups {
            var candidates: [(id: String, epoch: Double)] = []
            if let file = themeFileValue(for: name) { candidates.append(file) }
            if let defaults = UserDefaults(suiteName: name),
               let suiteId = defaults.string(forKey: themeKey) {
                candidates.append((suiteId, defaults.double(forKey: "themeAppliedAt")))
            }
            for candidate in candidates where best == nil || candidate.epoch > best!.epoch {
                best = candidate
            }
        }
        return best?.id
    }

    static func bool(_ key: String) -> Bool? {
        cacheLock.lock()
        if let cached = boolCache[key] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()
        let value: Bool?
        var groupValue: Bool?
        for name in accessibleGroups {
            if let defaults = UserDefaults(suiteName: name),
               let flag = PrefValidation.boolValue(defaults.object(forKey: key)) {
                groupValue = flag
                break
            }
        }
        if let groupValue {
            value = groupValue
        } else {
            value = PrefValidation.boolValue(UserDefaults.standard.object(forKey: key))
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
