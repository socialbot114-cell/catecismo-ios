import Foundation

/// A private note on one paragraph of a guide or of the Catechism. It is stored on this device only.
struct ParagraphNote: Codable, Equatable, Identifiable {
    /// Notes are short remarks; longer text is cut when saved.
    static let maxLength = 2000

    let guideID: String
    /// Indexes, like `ReadingPosition`, so a note opens on the paragraph it was written for.
    let chapter: Int
    let paragraph: Int
    var text: String
    var updatedAt: Date

    var id: String { Self.key(guideID: guideID, chapter: chapter, paragraph: paragraph) }

    static func key(guideID: String, chapter: Int, paragraph: Int) -> String {
        "\(guideID)#\(chapter)#\(paragraph)"
    }

    /// Trims surrounding whitespace and applies the length limit. Blank text becomes an empty string.
    static func cleaned(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
