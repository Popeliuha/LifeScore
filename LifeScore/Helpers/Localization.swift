import Foundation

/// The app's own language setting, independent of the iPhone's language:
/// chosen on first launch and switchable in Settings without a restart.
enum AppLanguage: String, CaseIterable, Identifiable {
    case uk
    case en

    static let storageKey = "appLanguage"

    var id: String { rawValue }

    /// Written in the language itself, so it reads right whichever is selected.
    var nativeName: String {
        switch self {
        case .uk: "Українська"
        case .en: "English"
        }
    }

    /// Dates, months and numbers. en_GB keeps day-month order and a
    /// Monday-first week, like the rest of Europe.
    var locale: Locale {
        Locale(identifier: self == .uk ? "uk_UA" : "en_GB")
    }

    /// The selected language, or the iPhone's best match before the user picks.
    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? deviceDefault
    }

    /// Whether the user has picked a language yet (first-launch screen).
    static var isChosen: Bool {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") != nil
    }

    static var deviceDefault: AppLanguage {
        Locale.preferredLanguages.first?.hasPrefix("uk") == true ? .uk : .en
    }

    static func select(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: storageKey)
        // System-drawn parts (share sheet, permission prompts) follow this
        // from the next launch on.
        UserDefaults.standard.set([language.rawValue], forKey: "AppleLanguages")
    }
}

/// UI text by key, one JSON file per language: Strings/uk.json and
/// Strings/en.json (`"settings.health.footer": "…"`). Ukrainian is the
/// fallback when a key is missing in another language, then the key itself.
enum Strings {
    private static var tables: [AppLanguage: [String: String]] = [:]

    static func table(_ language: AppLanguage) -> [String: String] {
        if let table = tables[language] { return table }
        let table = Bundle.main.url(forResource: language.rawValue, withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
        tables[language] = table
        return table
    }

    static func text(_ key: String, in language: AppLanguage) -> String {
        table(language)[key] ?? table(.uk)[key] ?? key
    }
}

/// The text for `key` in the app's language.
func tr(_ key: String) -> String {
    Strings.text(key, in: AppLanguage.current)
}

/// The text for `key` in a given language (the first-launch screen shows both).
func tr(_ key: String, in language: AppLanguage) -> String {
    Strings.text(key, in: language)
}

/// A format text in the app's language, filled with `arguments`
/// (`%@` for text, `%lld` for whole numbers, `%1$@`… to reorder).
func tr(_ key: String, _ arguments: CVarArg...) -> String {
    String(format: tr(key), locale: AppLanguage.current.locale, arguments: arguments)
}
