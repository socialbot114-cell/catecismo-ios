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

/// A piece of a snippet. Words that a query term matches are flagged so the view can highlight them.
struct SnippetSegment: Equatable {
    let text: String
    let isMatch: Bool
}

/// Conservative singular/plural normalizer for folded (lowercase, accent-free) words.
///
/// Only plural endings are removed, and only from words of at least 4 letters; the first rule
/// that fits wins and a stem is never shorter than 3 letters. Examples: "orações" → "oracao",
/// "pães" → "pao", "virtudes" → "virtude", "pecados" → "pecado", "leis" → "lei",
/// "animais" → "animal", "papéis" → "papel", "mulheres" → "mulher", "homens" → "homem".
/// "-ais" and "-eis" need 5 letters, so "mais" and "leis" are not turned into "mal" or "lel".
enum SearchStem {
    private static let rules: [(ending: String, replacement: String, minimumLength: Int)] = [
        ("oes", "ao", 4),
        ("aes", "ao", 4),
        ("aos", "ao", 4),
        ("ais", "al", 5),
        ("eis", "el", 5),
        ("ens", "em", 4),
        ("res", "r", 4),
        ("ses", "s", 4),
        ("zes", "z", 4),
        ("es", "e", 4),
        ("s", "", 4)
    ]

    static func stem(_ word: String) -> String {
        guard word.count >= 4, word.allSatisfy(\.isLetter) else { return word }
        for rule in rules where word.count >= rule.minimumLength && word.hasSuffix(rule.ending) {
            let candidate = String(word.dropLast(rule.ending.count)) + rule.replacement
            if candidate.count >= 3 { return candidate }
        }
        return word
    }
}

/// One word of a query, folded, with the stem that the matcher compares.
///
/// Matching rules, shared by passages, guides, prayers and highlights:
/// - Numbers ("2217") match as substrings, as before.
/// - Words shorter than 4 letters match as substrings, as before, and also when a passage word has
///   the same stem ("ato" finds "ato" and "atos", never "pecado").
/// - Longer words match only at the start of a passage word, on stems: the stems must be equal, or,
///   when the query stem has at least 6 letters, the passage stem must start with it ("pecado" finds
///   "pecados" and "pecadores"). A substring inside a word never matches ("ustica" does not find
///   "justica").
struct SearchTerm {
    let text: String
    let stem: String
    let isNumber: Bool

    /// `folded` must already be folded (lowercase, no accents).
    init(_ folded: String) {
        text = folded
        stem = SearchStem.stem(folded)
        isNumber = folded.allSatisfy(\.isNumber)
    }

    /// Whether one passage word, given in folded form with its stem, satisfies this term.
    func matches(word: String, stem wordStem: String) -> Bool {
        if isNumber { return word.contains(text) }
        if text.count < 4 { return word.contains(text) || wordStem == stem }
        return wordStem == stem || (stem.count >= 6 && wordStem.hasPrefix(stem))
    }
}

/// The folded words of a passage, each with its stem. Built once when the index is made.
struct SearchableText {
    let words: [String]
    let stems: [String]

    init(_ text: String) {
        let folded = LibrarySearchIndex.words(in: LibrarySearchIndex.fold(text))
        words = folded
        stems = folded.map { SearchStem.stem($0) }
    }

    func matches(_ term: SearchTerm) -> Bool {
        for (word, stem) in zip(words, stems) where term.matches(word: word, stem: stem) {
            return true
        }
        return false
    }

    func matchesAll(_ terms: [SearchTerm]) -> Bool {
        terms.allSatisfy { matches($0) }
    }

    /// True when the term is one of the passage's words, spelled exactly.
    func hasExactWord(_ term: SearchTerm) -> Bool {
        words.contains(term.text)
    }

    /// True when the phrase words appear next to each other, in this order.
    func containsPhrase(_ phrase: [String]) -> Bool {
        guard let first = phrase.first, phrase.count <= words.count else { return false }
        for start in 0...(words.count - phrase.count) where words[start] == first {
            if Array(words[start..<(start + phrase.count)]) == phrase { return true }
        }
        return false
    }
}

/// Precomputed words and stems, so each search is a scan over small arrays.
/// A passage matches when every query word matches one of its words, in any order.
struct LibrarySearchIndex {
    struct Location: Equatable {
        let guideID: String
        let chapter: Int
        let paragraph: Int
    }

    private struct Entry {
        let location: Location
        let text: SearchableText
        let title: SearchableText
    }

    private struct Ranked {
        let index: Int
        let rank: Int
    }

    private let guideMetadata: [(id: String, text: SearchableText)]
    private let entries: [Entry]
    private let chapterTitles: [String: [String]]
    private let paragraphs: [String: [[String]]]
    private let catechismNumbers: [Int: Location]
    static let maxHits = 60

    init(guides: [Guide]) {
        var metadata: [(id: String, text: SearchableText)] = []
        var entries: [Entry] = []
        var titles: [String: [String]] = [:]
        var paragraphs: [String: [[String]]] = [:]
        var numbers: [Int: Location] = [:]
        for guide in guides {
            let chapterTitlesText = guide.chapters.map(\.title).joined(separator: " ")
            let reflectionText = guide.chapters.compactMap(\.reflectionQuestions).flatMap { $0 }.joined(separator: " ")
            let metadataText = "\(guide.title) \(guide.category) \(guide.description) \(guide.context) \(chapterTitlesText) \(reflectionText)"
            metadata.append((id: guide.id, text: SearchableText(metadataText)))
            titles[guide.id] = guide.chapters.map(\.title)
            paragraphs[guide.id] = guide.chapters.map(\.paragraphs)
            for (chapterIndex, chapter) in guide.chapters.enumerated() {
                let title = SearchableText(chapter.title)
                for (paragraphIndex, paragraph) in chapter.paragraphs.enumerated() {
                    let location = Location(guideID: guide.id, chapter: chapterIndex, paragraph: paragraphIndex)
                    entries.append(Entry(location: location, text: SearchableText(paragraph), title: title))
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

    /// Letters and digits, split at everything else: "pré-batismo" gives "pre" and "batismo".
    static func words(in folded: String) -> [String] {
        folded.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map { String($0) }
    }

    /// The query as search terms. A query without letters or digits gives none.
    static func terms(in query: String) -> [SearchTerm] {
        words(in: fold(query)).map { SearchTerm($0) }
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
        var numberLocation: Location?

        if let number = Self.requestedParagraphNumber(in: query), let location = catechismNumbers[number] {
            numberLocation = location
            results.hits.append(hit(location, terms: []))
        }

        var matchedGuides = Set(guideMetadata.filter { $0.text.matchesAll(terms) }.map(\.id))
        if terms.map(\.text).joined().count >= 2 {
            let phrase = terms.map(\.text)
            var ranked: [Ranked] = []
            for (index, entry) in entries.enumerated() where entry.location != numberLocation && entry.text.matchesAll(terms) {
                ranked.append(Ranked(index: index, rank: rank(of: entry, terms: terms, phrase: phrase)))
            }
            // Best rank first. Equal ranks keep reading order, so the sort is deterministic.
            ranked.sort { $0.rank != $1.rank ? $0.rank > $1.rank : $0.index < $1.index }
            matchedGuides.formUnion(ranked.map { entries[$0.index].location.guideID })
            // Only the best hits are built (each one needs a snippet); the rest are only counted.
            let room = Self.maxHits - results.hits.count
            results.hits.append(contentsOf: ranked.prefix(room).map { hit(entries[$0.index].location, terms: terms) })
            results.truncated = ranked.count > room
        }
        results.guideIDs = guideMetadata.map(\.id).filter(matchedGuides.contains)
        return results
    }

    /// Tier 3: the whole query as an exact phrase. Tier 2: every word spelled exactly.
    /// Tier 1: matches through stems or substrings. A chapter title that matches adds 1 inside the tier.
    private func rank(of entry: Entry, terms: [SearchTerm], phrase: [String]) -> Int {
        let tier: Int
        if terms.count >= 2 && entry.text.containsPhrase(phrase) {
            tier = 3
        } else if terms.allSatisfy({ entry.text.hasExactWord($0) }) {
            tier = 2
        } else {
            tier = 1
        }
        return tier * 10 + (entry.title.matchesAll(terms) ? 1 : 0)
    }

    private func hit(_ location: Location, terms: [SearchTerm]) -> SearchHit {
        let text = (paragraphs[location.guideID]?[location.chapter][location.paragraph] ?? "").replacingOccurrences(of: "\n", with: " ")
        return SearchHit(
            guideID: location.guideID,
            chapterIndex: location.chapter,
            paragraphIndex: location.paragraph,
            chapterTitle: chapterTitles[location.guideID]?[location.chapter] ?? "",
            snippet: Self.snippet(of: text, matching: terms)
        )
    }

    /// A short excerpt centred on the first passage word that a query term matches, so the reader sees why the paragraph was found.
    static func snippet(of text: String, matching terms: [SearchTerm], radius: Int = 90) -> String {
        excerpt(of: text, around: firstMatch(in: text, terms: terms), radius: radius)
    }

    /// An excerpt centred on the first occurrence of a literal word.
    static func snippet(of text: String, around term: String?, radius: Int = 90) -> String {
        guard let term, !term.isEmpty else { return excerpt(of: text, around: nil, radius: radius) }
        let range = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive])
        return excerpt(of: text, around: range, radius: radius)
    }

    /// Splits a snippet into words and separators. Words that a query term matches are flagged.
    /// One-letter terms are not highlighted, as before, because they would mark most of the text.
    static func highlightSegments(of text: String, terms: [SearchTerm]) -> [SnippetSegment] {
        let usable = terms.filter { $0.text.count > 1 }
        var segments: [SnippetSegment] = []
        var start = text.startIndex
        while start < text.endIndex {
            let isWord = isWordCharacter(text[start])
            var end = text.index(after: start)
            while end < text.endIndex && isWordCharacter(text[end]) == isWord {
                end = text.index(after: end)
            }
            let piece = String(text[start..<end])
            segments.append(SnippetSegment(text: piece, isMatch: isWord && matchesAnyTerm(piece, terms: usable)))
            start = end
        }
        return segments
    }

    /// The first word of the passage, as written, that a query term matches.
    private static func firstMatch(in text: String, terms: [SearchTerm]) -> Range<String.Index>? {
        let usable = terms.filter { $0.text.count > 1 }
        guard !usable.isEmpty else { return nil }
        var start = text.startIndex
        while start < text.endIndex {
            guard isWordCharacter(text[start]) else {
                start = text.index(after: start)
                continue
            }
            var end = text.index(after: start)
            while end < text.endIndex && isWordCharacter(text[end]) {
                end = text.index(after: end)
            }
            if matchesAnyTerm(String(text[start..<end]), terms: usable) {
                return start..<end
            }
            start = end
        }
        return nil
    }

    /// Whether one word, as written in a passage, satisfies any query term.
    private static func matchesAnyTerm(_ word: String, terms: [SearchTerm]) -> Bool {
        let folded = fold(word)
        let stem = SearchStem.stem(folded)
        return terms.contains { $0.matches(word: folded, stem: stem) }
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }

    private static func excerpt(of text: String, around range: Range<String.Index>?, radius: Int) -> String {
        guard let range else {
            return text.count > radius * 2 ? String(text.prefix(radius * 2)) + "…" : text
        }
        let start = text.index(range.lowerBound, offsetBy: -radius, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(range.upperBound, offsetBy: radius, limitedBy: text.endIndex) ?? text.endIndex
        var result = String(text[start..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
        if start > text.startIndex { result = "…" + result }
        if end < text.endIndex { result += "…" }
        return result
    }
}
