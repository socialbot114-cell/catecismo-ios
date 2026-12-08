import Foundation

struct SearchHit: Identifiable, Hashable {
    let guideID: String
    let chapterIndex: Int
    let paragraphIndex: Int
    let chapterTitle: String
    let snippet: String
    var id: String { "\(guideID)#\(chapterIndex)#\(paragraphIndex)" }
}

struct LibrarySearchResults: Equatable {
    var guideIDs: [String] = []
    var hits: [SearchHit] = []
    var truncated = false
    var isEmpty: Bool { guideIDs.isEmpty && hits.isEmpty }
}

/// Precomputed, accent- and case-folded text so each search is a plain substring scan.
/// A passage matches when it contains every word of the query, in any order.
struct LibrarySearchIndex {
    struct Location: Equatable {
        let guideID: String
        let chapter: Int
        let paragraph: Int
    }

    private struct Entry {
        let location: Location
        let folded: String
    }

    private let guideMetadata: [(id: String, folded: String)]
    private let entries: [Entry]
    private let chapterTitles: [String: [String]]
    private let paragraphs: [String: [[String]]]
    private let catechismNumbers: [Int: Location]
    static let maxHits = 60

    init(guides: [Guide]) {
        var metadata: [(id: String, folded: String)] = []
        var entries: [Entry] = []
        var titles: [String: [String]] = [:]
        var paragraphs: [String: [[String]]] = [:]
        var numbers: [Int: Location] = [:]
        for guide in guides {
            let chapterTitlesText = guide.chapters.map(\.title).joined(separator: " ")
            let reflectionText = guide.chapters.compactMap(\.reflectionQuestions).flatMap { $0 }.joined(separator: " ")
            metadata.append((id: guide.id, folded: Self.fold("\(guide.title) \(guide.category) \(guide.description) \(guide.context) \(chapterTitlesText) \(reflectionText)")))
            titles[guide.id] = guide.chapters.map(\.title)
            paragraphs[guide.id] = guide.chapters.map(\.paragraphs)
            for (chapterIndex, chapter) in guide.chapters.enumerated() {
                for (paragraphIndex, paragraph) in chapter.paragraphs.enumerated() {
                    let location = Location(guideID: guide.id, chapter: chapterIndex, paragraph: paragraphIndex)
                    entries.append(Entry(location: location, folded: Self.fold(paragraph)))
                    if guide.isCatechism, let number = CatechismText.number(of: paragraph), numbers[number] == nil {
                        numbers[number] = location
                    }
                }
            }
        }
        guideMetadata = metadata
        self.entries = entries
        chapterTitles = titles
        self.paragraphs = paragraphs
        catechismNumbers = numbers
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "\n", with: " ")
    }

    static func terms(in query: String) -> [String] {
        fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// "§1234", "§ 1234", "1234" or "n. 1234" jump straight to that Catechism paragraph.
    static func requestedParagraphNumber(in query: String) -> Int? {
        var text = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        for prefix in ["§§", "§", "n.", "n°", "nº", "#"] where text.hasPrefix(prefix) {
            text = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
            break
        }
        guard (1...4).contains(text.count), text.allSatisfy(\.isNumber) else { return nil }
        return Int(text)
    }

    func location(ofParagraph number: Int) -> Location? { catechismNumbers[number] }

    func search(_ query: String) -> LibrarySearchResults {
        let terms = Self.terms(in: query)
        guard !terms.isEmpty else { return LibrarySearchResults() }
        var results = LibrarySearchResults()

        if let number = Self.requestedParagraphNumber(in: query), let location = catechismNumbers[number] {
            results.hits.append(hit(location, terms: []))
        }

        func matches(_ text: String) -> Bool { terms.allSatisfy { text.contains($0) } }

        var matchedGuides = Set(guideMetadata.filter { matches($0.folded) }.map(\.id))
        if terms.joined().count >= 2 {
            let phrase = terms.joined(separator: " ")
            let found = entries.filter { matches($0.folded) }
            matchedGuides.formUnion(found.map(\.location.guideID))
            // Passages with the exact phrase come first.
            let ordered = found.filter { $0.folded.contains(phrase) } + found.filter { !$0.folded.contains(phrase) }
            let shown = Set(results.hits.map(\.id))
            for entry in ordered {
                let candidate = hit(entry.location, terms: terms)
                if shown.contains(candidate.id) { continue }
                if results.hits.count == Self.maxHits {
                    results.truncated = true
                    break
                }
                results.hits.append(candidate)
            }
        }
        results.guideIDs = guideMetadata.map(\.id).filter(matchedGuides.contains)
        return results
    }

    private func hit(_ location: Location, terms: [String]) -> SearchHit {
        let text = paragraphs[location.guideID]?[location.chapter][location.paragraph] ?? ""
        return SearchHit(
            guideID: location.guideID,
            chapterIndex: location.chapter,
            paragraphIndex: location.paragraph,
            chapterTitle: chapterTitles[location.guideID]?[location.chapter] ?? "",
            snippet: Self.snippet(of: text.replacingOccurrences(of: "\n", with: " "), around: terms.first)
        )
    }

    /// A short excerpt centered on the first match, so the reader sees why the paragraph was found.
    static func snippet(of text: String, around term: String?, radius: Int = 90) -> String {
        guard let term, !term.isEmpty,
              let range = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) else {
            return text.count > radius * 2 ? String(text.prefix(radius * 2)) + "…" : text
        }
        let start = text.index(range.lowerBound, offsetBy: -radius, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(range.upperBound, offsetBy: radius, limitedBy: text.endIndex) ?? text.endIndex
        var excerpt = String(text[start..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
        if start > text.startIndex { excerpt = "…" + excerpt }
        if end < text.endIndex { excerpt += "…" }
        return excerpt
    }
}
