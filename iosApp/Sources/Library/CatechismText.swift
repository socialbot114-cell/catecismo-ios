import Foundation

/// Reads the numbering and cross references printed inside the Catechism and the guides.
enum CatechismText {
    static let validNumbers = 1...2865

    /// Leading "1234." number of a Catechism paragraph.
    static func number(of paragraph: String) -> Int? {
        guard let dot = paragraph.firstIndex(of: ".") else { return nil }
        let prefix = paragraph[paragraph.startIndex..<dot]
        guard (1...4).contains(prefix.count), let value = Int(prefix), validNumbers.contains(value) else { return nil }
        return value
    }

    private static let relatedNote = try! NSRegularExpression(
        pattern: #"\(\s*Par[aá]grafos?\s+relacionados?\s*:?\s*([\d\s,;.\-–e]*)\)"#,
        options: [.caseInsensitive]
    )
    private static let sectionSign = try! NSRegularExpression(pattern: #"§§?\s*(\d[\d\s,\-–]*)"#)
    private static let numberRange = try! NSRegularExpression(pattern: #"(\d{1,4})(?:\s*[-–]\s*(\d{1,4}))?"#)

    /// The paragraph body without its number and without the "related paragraphs" notes.
    static func displayText(of paragraph: String) -> String {
        var text = paragraph
        if let number = number(of: paragraph) {
            text = String(text.dropFirst(String(number).count + 1))
        }
        let range = NSRange(text.startIndex..., in: text)
        text = relatedNote.stringByReplacingMatches(in: text, range: range, withTemplate: "")
        return text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Numbers listed in "(Parágrafos relacionados: …)" notes, in reading order and without duplicates.
    static func relatedNumbers(in paragraph: String) -> [Int] {
        captures(of: relatedNote, in: paragraph).flatMap(references).uniqued()
    }

    /// References written as "§27" or "cf. §§27-30, 50" in the authored guides. A range yields its first paragraph.
    static func citedReferences(in text: String) -> [ParagraphReference] {
        captures(of: sectionSign, in: text).flatMap { list -> [ParagraphReference] in
            ranges(in: list).map { ParagraphReference(start: $0.0, end: $0.1) }
        }.uniqued()
    }

    private static func references(_ list: String) -> [Int] {
        ranges(in: list).map(\.0)
    }

    private static func ranges(in list: String) -> [(Int, Int?)] {
        let whole = NSRange(list.startIndex..., in: list)
        return numberRange.matches(in: list, range: whole).compactMap { match in
            guard let first = Range(match.range(at: 1), in: list), let start = Int(list[first]),
                  validNumbers.contains(start) else { return nil }
            let end = Range(match.range(at: 2), in: list).flatMap { Int(list[$0]) }
            return (start, end)
        }
    }

    private static func captures(of expression: NSRegularExpression, in text: String) -> [String] {
        expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            Range(match.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
}

struct ParagraphReference: Hashable, Identifiable {
    let start: Int
    var end: Int? = nil

    var id: String { label }
    var label: String { end.map { "§§\(start)–\($0)" } ?? "§\(start)" }
}

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
