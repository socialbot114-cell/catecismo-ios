import CoreSpotlight
import Foundation
import UniformTypeIdentifiers

/// Makes the guides, prayers and Catechism themes findable in Spotlight, on the device only.
/// Paragraphs are left out on purpose: 2,865 results would bury everything else.
/// Each item's unique identifier is the link that opens it.
enum SpotlightIndexer {
    static let domainIdentifier = "catecismo.content"

    private struct Entry {
        let title: String
        let detail: String?
        let route: Route
    }

    /// Replaces the items of the domain with the current language's items. The work runs off the main thread.
    static func reindex(guides: [Guide], prayerBook: PrayerBook, locale: Locale) {
        Task.detached(priority: .utility) {
            let items = SpotlightIndexer.items(guides: guides, prayerBook: prayerBook, locale: locale)
            let index = CSSearchableIndex.default()
            index.deleteSearchableItems(withDomainIdentifiers: [SpotlightIndexer.domainIdentifier]) { _ in
                index.indexSearchableItems(items) { _ in }
            }
        }
    }

    /// The route a tapped Spotlight result opens.
    static func route(from activity: NSUserActivity) -> Route? {
        guard let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
              let url = URL(string: identifier) else { return nil }
        return DeepLink.route(from: url)
    }

    static func items(guides: [Guide], prayerBook: PrayerBook, locale: Locale) -> [CSSearchableItem] {
        var entries = guides.map { Entry(title: $0.title, detail: $0.description, route: .guide($0.id, nil)) }
        entries += prayerBook.prayers.map { Entry(title: $0.title, detail: nil, route: .prayer($0.id)) }
        entries += CatechismThemes.all.map { theme in
            Entry(
                title: L10n.string(theme.titleKey, locale),
                detail: "§§" + theme.rangeText,
                route: .paragraph(theme.firstParagraph)
            )
        }
        return entries.compactMap { entry in
            guard let url = DeepLink.url(for: entry.route) else { return nil }
            let attributes = CSSearchableItemAttributeSet(contentType: .text)
            attributes.title = entry.title
            attributes.contentDescription = entry.detail
            return CSSearchableItem(
                uniqueIdentifier: url.absoluteString,
                domainIdentifier: SpotlightIndexer.domainIdentifier,
                attributeSet: attributes
            )
        }
    }
}
