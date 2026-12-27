import AppIntents
import Foundation

// The intents run inside the app. Each one only posts its route to RouteInbox, the same path links and Spotlight use.

/// Opens the paragraph of the day.
struct OpenParagraphOfTheDayIntent: AppIntent {
    static var title: LocalizedStringResource = "Parágrafo do dia"
    static var description = IntentDescription("Abre o parágrafo de hoje do Catecismo.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        RouteInbox.shared.post(.paragraph(Daily.paragraphNumber(on: Date())))
        return .result()
    }
}

/// Opens one numbered paragraph of the Catechism.
struct OpenParagraphIntent: AppIntent {
    static var title: LocalizedStringResource = "Abrir parágrafo"
    static var description = IntentDescription("Abre um parágrafo do Catecismo pelo número.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Número")
    var number: Int

    @MainActor
    func perform() async throws -> some IntentResult {
        guard CatechismText.validNumbers.contains(number) else {
            throw ParagraphIntentError.outOfRange
        }
        RouteInbox.shared.post(.paragraph(number))
        return .result()
    }
}

/// Opens the Rosary.
struct PrayRosaryIntent: AppIntent {
    static var title: LocalizedStringResource = "Rezar o terço"
    static var description = IntentDescription("Abre o terço.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        RouteInbox.shared.post(.rosary)
        return .result()
    }
}

/// Shown by Shortcuts and Siri when the paragraph number is outside 1…2865.
enum ParagraphIntentError: Error, CustomLocalizedStringResourceConvertible {
    case outOfRange

    var localizedStringResource: LocalizedStringResource {
        "Escolha um parágrafo entre 1 e 2865."
    }
}

/// Phrases that Siri and Spotlight offer without any setup. The phrases are localized in AppShortcuts.xcstrings.
struct CatecismoShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenParagraphOfTheDayIntent(),
            phrases: [
                "Parágrafo do dia no \(.applicationName)",
                "Abrir o parágrafo do dia no \(.applicationName)",
            ],
            shortTitle: "Parágrafo do dia",
            systemImageName: "book"
        )
        AppShortcut(
            intent: PrayRosaryIntent(),
            phrases: [
                "Rezar o terço no \(.applicationName)",
            ],
            shortTitle: "Rezar o terço",
            systemImageName: "hands.and.sparkles"
        )
    }
}
