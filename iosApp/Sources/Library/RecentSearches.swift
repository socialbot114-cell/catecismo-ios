import Foundation

/// The last searches the reader ran, newest first. Stored only on this device, as JSON in `@AppStorage`.
struct RecentSearches {
    static let storageKey = "catecismo.recentSearches"
    static let limit = 8

    /// Reads the stored JSON array. Unreadable data gives an empty list. Blank and repeated entries are dropped.
    static func decode(_ stored: String) -> [String] {
        guard let data = stored.data(using: .utf8),
              let values = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        var searches: [String] = []
        for value in values {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !searches.contains(where: { comparisonKey($0) == comparisonKey(trimmed) }) else { continue }
            searches.append(trimmed)
            if searches.count == limit { break }
        }
        return searches
    }

    static func encode(_ searches: [String]) -> String {
        guard let data = try? JSONEncoder().encode(Array(searches.prefix(limit))) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// Puts `search` first. An earlier copy that differs only in case, accents or spacing is replaced.
    /// The list keeps at most `limit` entries. A blank search changes nothing.
    static func insert(_ search: String, into searches: [String]) -> [String] {
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return searches }
        let key = comparisonKey(trimmed)
        let others = searches.filter { comparisonKey($0) != key }
        return Array(([trimmed] + others).prefix(limit))
    }

    /// Form used to recognise a repeated search: folded, with runs of spaces collapsed.
    static func comparisonKey(_ search: String) -> String {
        LibrarySearchIndex.fold(search).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
