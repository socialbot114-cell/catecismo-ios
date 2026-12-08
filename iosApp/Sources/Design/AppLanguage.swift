import Foundation
import SwiftUI

enum AppLanguageChoice: String, CaseIterable, Identifiable {
    case system = "system"
    case portuguese = "pt-BR"
    case english = "en"
    case spanish = "es"
    case french = "fr"

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .system: return "Idioma do dispositivo"
        case .portuguese: return "Português (Brasil)"
        case .english: return "English"
        case .spanish: return "Español"
        case .french: return "Français"
        }
    }
}

enum AppLanguage {
    static let preferenceKey = "catecismo.language"

    static func locale(for selection: String) -> Locale {
        if selection == AppLanguageChoice.system.rawValue {
            return Locale(identifier: contentTag(for: Locale(identifier: Locale.preferredLanguages.first ?? "pt-BR")))
        }
        return Locale(identifier: selection)
    }

    static func contentTag(for locale: Locale) -> String {
        let identifier = locale.identifier.replacingOccurrences(of: "_", with: "-")
        let language = identifier.split(separator: "-").first?.lowercased() ?? "pt"
        switch language {
        case "en": return "en"
        case "es": return "es"
        case "fr": return "fr"
        default: return "pt-BR"
        }
    }
}

/// Strings that are needed outside of `Text` (navigation titles, share text, formats).
///
/// `String(localized:locale:)` only uses the locale for formatting and still reads the
/// device language, so the in-app language choice has to load the matching bundle.
enum L10n {
    static func string(_ key: String, _ locale: Locale) -> String {
        let tag = AppLanguage.contentTag(for: locale)
        guard let path = Bundle.main.path(forResource: tag, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func format(_ key: String, _ locale: Locale, _ arguments: CVarArg...) -> String {
        String(format: string(key, locale), locale: locale, arguments: arguments)
    }
}
