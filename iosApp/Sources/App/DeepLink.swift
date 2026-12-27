import Combine
import Foundation

/// Links of the form `catecismo://…`. App Intents, Spotlight and the reminder use the same routes.
///
/// - `catecismo://paragrafo/27` opens §27 (1…2865)
/// - `catecismo://guia/<guideID>` opens a guide; `catecismo://guia/<guideID>/<chapter>` opens a chapter (1-based)
/// - `catecismo://oracao/<prayerID>` opens a prayer
/// - `catecismo://terco` opens the Rosary; `catecismo://hoje` opens the paragraph of the day
///
/// The English names `paragraph`, `guide`, `prayer`, `rosary` and `today` are accepted as well.
enum DeepLink {
    static let scheme = "catecismo"

    private enum Destination {
        case paragraph, guide, prayer, rosary, today
    }

    private static let destinations: [String: Destination] = [
        "paragrafo": .paragraph, "paragraph": .paragraph,
        "guia": .guide, "guide": .guide,
        "oracao": .prayer, "prayer": .prayer,
        "terco": .rosary, "rosary": .rosary,
        "hoje": .today, "today": .today,
    ]

    private static let prayerIDCharacters = Set("abcdefghijklmnopqrstuvwxyz0123456789-")

    /// The route a link opens, or nil for anything that is not one of the forms above.
    /// `today` decides which paragraph `catecismo://hoje` opens.
    static func route(from url: URL, today: Date = Date()) -> Route? {
        guard url.scheme?.lowercased() == scheme,
              let host = url.host?.lowercased(),
              let destination = destinations[host] else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch destination {
        case .paragraph:
            guard parts.count == 1, let number = wholeNumber(parts[0]),
                  CatechismText.validNumbers.contains(number) else { return nil }
            return .paragraph(number)
        case .guide:
            guard let id = parts.first, isGuideID(id) else { return nil }
            switch parts.count {
            case 1:
                return .guide(id, nil)
            case 2:
                guard let chapter = wholeNumber(parts[1]), chapter >= 1 else { return nil }
                return .guide(id, ReadingPosition(chapter: chapter - 1, paragraph: 0))
            default:
                return nil
            }
        case .prayer:
            guard parts.count == 1, isPrayerID(parts[0]) else { return nil }
            return .prayer(parts[0])
        case .rosary:
            return parts.isEmpty ? .rosary : nil
        case .today:
            return parts.isEmpty ? .paragraph(Daily.paragraphNumber(on: today)) : nil
        }
    }

    /// The link that opens `route`, or nil when the route has no valid form.
    /// A guide position is written as its chapter only; the paragraph inside a chapter is not part of the link.
    static func url(for route: Route) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        switch route {
        case .paragraph(let number):
            guard CatechismText.validNumbers.contains(number) else { return nil }
            components.host = "paragrafo"
            components.path = "/\(number)"
        case .guide(let id, let position):
            guard isGuideID(id) else { return nil }
            components.host = "guia"
            components.path = "/" + id
            if let position {
                guard position.chapter >= 0 else { return nil }
                components.path += "/\(position.chapter + 1)"
            }
        case .prayer(let id):
            guard isPrayerID(id) else { return nil }
            components.host = "oracao"
            components.path = "/" + id
        case .rosary:
            components.host = "terco"
        }
        return components.url
    }

    private static func isGuideID(_ id: String) -> Bool {
        BundleGuideRepository.guideIDs.contains(id) || BundleGuideRepository.catechismIDs.contains(id)
    }

    private static func isPrayerID(_ id: String) -> Bool {
        !id.isEmpty && id.allSatisfy { prayerIDCharacters.contains($0) }
    }

    /// Digits only, so signs, decimals and spaces are rejected before the number is parsed.
    private static func wholeNumber(_ text: String) -> Int? {
        guard !text.isEmpty, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(text)
    }
}

/// Holds one route requested from outside the reader's own navigation: a link, an App Intent, a Spotlight result or a tapped reminder.
/// RootView opens it once the library is loaded, so a route that starts the app is kept until then.
@MainActor
final class RouteInbox: ObservableObject {
    static let shared = RouteInbox()

    @Published private(set) var pendingRoute: Route?

    func post(_ route: Route) {
        pendingRoute = route
    }

    /// Returns the pending route once and clears it.
    func consume() -> Route? {
        let route = pendingRoute
        pendingRoute = nil
        return route
    }
}

extension Route {
    /// Whether the bundled content has the destination, so a link to a missing guide, paragraph or prayer opens nothing instead of a blank screen.
    @MainActor
    func isAvailable(in library: LibraryViewModel) -> Bool {
        switch self {
        case .guide(let id, _):
            return library.guide(withID: id) != nil
        case .paragraph(let number):
            return library.location(ofParagraph: number) != nil
        case .prayer(let id):
            return library.prayerBook.prayer(id) != nil
        case .rosary:
            return true
        }
    }
}
