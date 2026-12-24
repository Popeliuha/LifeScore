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

/// Translations live in en.lproj/App.strings, keyed by the Ukrainian text.
/// A separate table (not Localizable) keeps SwiftUI from translating plain
/// literals by the iPhone's language behind the app setting's back.
private let englishBundle: Bundle? = Bundle.main.path(forResource: "en", ofType: "lproj").flatMap(Bundle.init(path:))

/// The text in the app's language. Ukrainian is the key itself.
func tr(_ key: String) -> String {
    guard AppLanguage.current == .en, let bundle = englishBundle else { return key }
    return bundle.localizedString(forKey: key, value: key, table: "App")
}

/// A format string in the app's language, filled with `arguments`
/// (`%@` for text, `%lld` for whole numbers, `%1$@`… to reorder).
func tr(_ key: String, _ arguments: CVarArg...) -> String {
    String(format: tr(key), locale: AppLanguage.current.locale, arguments: arguments)
}
