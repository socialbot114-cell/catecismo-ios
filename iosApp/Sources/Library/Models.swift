import Foundation

struct Guide: Codable, Identifiable, Hashable {
    let id: String
    var title: String
    let author: String
    let year: Int
    let category: String
    var description: String
    var context: String
    let chapters: [Chapter]
    let sourceURL: String
    /// Language of the bundled text. The Catechism parts are always Portuguese, even when the UI is not.
    var contentLanguage: String = "pt-BR"

    var chapterCount: Int { chapters.count }
    var paragraphCount: Int { chapters.reduce(0) { $0 + $1.paragraphs.count } }
    var isCatechism: Bool { id.hasPrefix(Self.catechismPrefix) }
    /// Progress and reading position are stored per text edition.
    var storageKey: String { contentLanguage == "pt-BR" ? id : "\(id)@\(contentLanguage)" }

    static let catechismPrefix = "catecismo-"

    enum CodingKeys: String, CodingKey {
        case id, title, author, year, category, description, context, chapters, sourceURL = "sourceUrl"
    }
}

struct Chapter: Codable, Hashable {
    let title: String
    let paragraphs: [String]
    var reflectionQuestions: [String]? = nil
}

struct Quote: Codable, Hashable, Identifiable {
    let id: String
    let guideID: String
    let text: String
    let date: Date
    var chapterIndex: Int? = nil
    var paragraphIndex: Int? = nil

    /// Catechism passages are identified by their number, so a quote survives corrections to the text.
    func matches(guideID: String, text: String) -> Bool {
        guard self.guideID == guideID else { return false }
        if self.text == text { return true }
        guard guideID.hasPrefix(Guide.catechismPrefix),
              let number = CatechismText.number(of: text) else { return false }
        return CatechismText.number(of: self.text) == number
    }
}

struct ReadingPosition: Codable, Hashable {
    var chapter: Int
    var paragraph: Int
}

struct Prayer: Codable, Identifiable, Hashable {
    let id: String
    let group: String
    let title: String
    let paragraphs: [String]
}

struct Mystery: Codable, Hashable {
    let title: String
    let meditation: String
    let reference: String
}

struct MysterySet: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let items: [Mystery]
}

struct PrayerBook: Codable, Hashable {
    var prayers: [Prayer] = []
    var mysteries: [MysterySet] = []

    func prayer(_ id: String) -> Prayer? { prayers.first { $0.id == id } }
    func mysterySet(_ id: String) -> MysterySet? { mysteries.first { $0.id == id } }
}
