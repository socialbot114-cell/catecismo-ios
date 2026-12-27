import Combine
import Foundation

enum LibraryLoadState: Equatable {
    case loading
    case loaded
    case failed(String)
}

/// Bundled content plus the reader's own data, which never leaves the device.
final class LibraryViewModel: ObservableObject {
    @Published private(set) var guides: [Guide] = []
    @Published private(set) var prayerBook = PrayerBook()
    @Published private(set) var completedChapters: [String: Set<Int>] = [:]
    @Published private(set) var favorites: Set<String> = []
    @Published private(set) var quotes: [Quote] = []
    /// Keyed by `ParagraphNote.id`.
    @Published private(set) var notes: [String: ParagraphNote] = [:]
    @Published private(set) var positions: [String: ReadingPosition] = [:]
    @Published private(set) var readingSeconds: TimeInterval = 0
    @Published private(set) var readingDays: Set<String> = []
    @Published private(set) var lastReadKey: String?
    /// Incremented whenever a new set of guides is loaded (for example after a language change).
    @Published private(set) var contentVersion = 0
    @Published private(set) var loadState = LibraryLoadState.loading
    private(set) var searchIndex = LibrarySearchIndex(guides: [])

    private let defaults: UserDefaults
    private let repository: BundleGuideRepository
    private var loadGeneration = 0
    /// Fractions saved by versions before 2.0.0, converted to chapters when first needed.
    private var legacyProgress: [String: Double] = [:]

    private enum Keys {
        static let legacyProgress = "catecismo.progress"
        static let completedChapters = "catecismo.completedChapters"
        static let favorites = "catecismo.favorites"
        static let quotes = "catecismo.quotes"
        static let notes = "catecismo.notes"
        static let positions = "catecismo.positions"
        static let readingSeconds = "catecismo.readingSeconds"
        static let readingDays = "catecismo.readingDays"
        static let lastRead = "catecismo.lastRead"
    }

    init(defaults: UserDefaults = .standard, repository: BundleGuideRepository = BundleGuideRepository()) {
        self.defaults = defaults
        self.repository = repository
        restoreUserData()
    }

    // MARK: - Content

    func guide(withID id: String) -> Guide? { guides.first { $0.id == id } }

    /// Where a Catechism paragraph number lives.
    func location(ofParagraph number: Int) -> (guide: Guide, position: ReadingPosition)? {
        guard let location = searchIndex.location(ofParagraph: number),
              let guide = guide(withID: location.guideID) else { return nil }
        return (guide, ReadingPosition(chapter: location.chapter, paragraph: location.paragraph))
    }

    /// Decodes the bundled texts off the main thread; only the latest request is applied.
    func load(languageCode: String = "pt-BR") {
        loadGeneration += 1
        let generation = loadGeneration
        if guides.isEmpty { loadState = .loading }
        let repository = repository
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result {
                let guides = try repository.loadGuides(languageCode: languageCode)
                let prayers = try repository.loadPrayerBook(languageCode: languageCode)
                return (guides, prayers, LibrarySearchIndex(guides: guides))
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, generation == self.loadGeneration else { return }
                switch result {
                case .success(let (guides, prayers, index)):
                    self.searchIndex = index
                    self.guides = guides
                    self.prayerBook = prayers
                    self.contentVersion += 1
                    self.loadState = .loaded
                case .failure(let error):
                    self.guides = []
                    self.searchIndex = LibrarySearchIndex(guides: [])
                    self.loadState = .failed(error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Progress

    func completedChapters(for guide: Guide) -> Set<Int> {
        if let stored = completedChapters[guide.storageKey] {
            return stored.filter { guide.chapters.indices.contains($0) }
        }
        guard let fraction = legacyProgress[guide.storageKey], fraction > 0 else { return [] }
        // Translated guides had only two chapters before 2.0.0, except the one added in 1.2.3.
        let wasShort = guide.contentLanguage != "pt-BR" && guide.id != "esperanca-que-sustenta"
        let previousCount = wasShort ? 2 : guide.chapterCount
        let finished = min(Int((fraction * Double(previousCount)).rounded()), guide.chapterCount)
        return Set(0..<max(finished, 0))
    }

    func completion(for guide: Guide) -> Double {
        guard guide.chapterCount > 0 else { return 0 }
        return Double(completedChapters(for: guide).count) / Double(guide.chapterCount)
    }

    func completeChapter(at index: Int, in guide: Guide, on date: Date = Date()) {
        guard guide.chapters.indices.contains(index) else { return }
        var completed = completedChapters(for: guide)
        completed.insert(index)
        completedChapters[guide.storageKey] = completed
        readingDays.insert(Self.dayKey(date))
        save()
    }

    /// Counts today towards the streak (for example after praying the Rosary).
    func markActiveDay(_ date: Date = Date()) {
        readingDays.insert(Self.dayKey(date))
        save()
    }

    var startedGuideCount: Int { guides.filter { completion(for: $0) > 0 }.count }
    var readingMinutes: Int { Int(readingSeconds / 60) }

    /// Consecutive days with reading, counting back from today (or from yesterday, before today's reading).
    func streak(on date: Date = Date(), calendar: Calendar = .current) -> Int {
        let gregorian = Self.gregorian(matching: calendar)
        var day = gregorian.startOfDay(for: date)
        if !readingDays.contains(Self.dayKey(day, calendar: gregorian)) {
            guard let yesterday = gregorian.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while readingDays.contains(Self.dayKey(day, calendar: gregorian)) {
            count += 1
            guard let previous = gregorian.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Day keys are always Gregorian, so a device on the Buddhist or Japanese calendar writes and reads the same keys.
    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = gregorian(matching: calendar).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// A Gregorian calendar in the same time zone as `calendar`.
    private static func gregorian(matching calendar: Calendar) -> Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = calendar.timeZone
        return result
    }

    // MARK: - Weekly goal

    /// The seven days of the week containing `date`, starting on the calendar's first weekday, flagged when they have reading.
    func activeDays(inWeekOf date: Date = Date(), calendar: Calendar = .current) -> [(date: Date, isActive: Bool)] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        var days: [(date: Date, isActive: Bool)] = []
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start) else { continue }
            days.append((date: day, isActive: readingDays.contains(Self.dayKey(day, calendar: calendar))))
        }
        return days
    }

    func activeDayCount(inWeekOf date: Date = Date(), calendar: Calendar = .current) -> Int {
        activeDays(inWeekOf: date, calendar: calendar).filter { $0.isActive }.count
    }

    /// Catechism sections completed out of all sections in the four parts.
    var catechismProgress: (completed: Int, total: Int) {
        let parts = guides.filter(\.isCatechism)
        let completed = parts.reduce(0) { $0 + completedChapters(for: $1).count }
        let total = parts.reduce(0) { $0 + $1.chapterCount }
        return (completed: completed, total: total)
    }

    /// The guide the reader opened most recently, falling back to any guide that is started but not finished.
    var continueReadingGuide: Guide? {
        if let lastReadKey, let guide = guides.first(where: { $0.storageKey == lastReadKey }), completion(for: guide) < 1 {
            return guide
        }
        return guides.first { completion(for: $0) > 0 && completion(for: $0) < 1 }
    }

    // MARK: - Reading position

    func position(for guide: Guide) -> ReadingPosition? {
        guard let position = positions[guide.storageKey], guide.chapters.indices.contains(position.chapter) else { return nil }
        let paragraphCount = guide.chapters[position.chapter].paragraphs.count
        return ReadingPosition(chapter: position.chapter, paragraph: min(max(position.paragraph, 0), max(paragraphCount - 1, 0)))
    }

    func savePosition(_ position: ReadingPosition, for guide: Guide) {
        guard guide.chapters.indices.contains(position.chapter) else { return }
        guard positions[guide.storageKey] != position || lastReadKey != guide.storageKey else { return }
        positions[guide.storageKey] = position
        lastReadKey = guide.storageKey
        save()
    }

    /// Adds wall-clock time spent reading. Long idle sessions are capped so a forgotten screen does not inflate the total.
    func addReadingTime(_ seconds: TimeInterval, on date: Date = Date()) {
        guard seconds >= 1 else { return }
        readingSeconds += min(seconds, 2 * 60 * 60)
        if seconds >= 20 { readingDays.insert(Self.dayKey(date)) }
        save()
    }

    // MARK: - Favorites and quotes

    func isFavorite(_ id: String) -> Bool { favorites.contains(id) }
    func toggleFavorite(_ id: String) {
        favorites.formSymmetricDifference([id])
        save()
    }

    func hasQuote(guideID: String, text: String) -> Bool { quotes.contains { $0.matches(guideID: guideID, text: text) } }

    /// Returns false when the same passage was already saved.
    @discardableResult
    func addQuote(guideID: String, text: String, chapterIndex: Int? = nil, paragraphIndex: Int? = nil) -> Bool {
        guard !hasQuote(guideID: guideID, text: text) else { return false }
        quotes.append(Quote(id: UUID().uuidString, guideID: guideID, text: text, date: Date(), chapterIndex: chapterIndex, paragraphIndex: paragraphIndex))
        save()
        return true
    }

    func removeQuote(_ quote: Quote) {
        quotes.removeAll { $0.id == quote.id }
        save()
    }

    func removeQuote(guideID: String, text: String) {
        quotes.removeAll { $0.matches(guideID: guideID, text: text) }
        save()
    }

    /// Where a saved quote sits today, even if it was saved by an earlier version without a location.
    func position(of quote: Quote, in guide: Guide) -> ReadingPosition? {
        for (chapterIndex, chapter) in guide.chapters.enumerated() {
            if let paragraph = chapter.paragraphs.firstIndex(where: { quote.matches(guideID: guide.id, text: $0) }) {
                return ReadingPosition(chapter: chapterIndex, paragraph: paragraph)
            }
        }
        return nil
    }

    // MARK: - Paragraph notes

    func note(guideID: String, chapter: Int, paragraph: Int) -> ParagraphNote? {
        notes[ParagraphNote.key(guideID: guideID, chapter: chapter, paragraph: paragraph)]
    }

    /// Saves the note on a paragraph. Blank text removes it; the text is trimmed and limited to `ParagraphNote.maxLength` characters.
    func setNote(_ text: String, guideID: String, chapter: Int, paragraph: Int, on date: Date = Date()) {
        let key = ParagraphNote.key(guideID: guideID, chapter: chapter, paragraph: paragraph)
        let cleaned = ParagraphNote.cleaned(text)
        if cleaned.isEmpty {
            guard notes[key] != nil else { return }
            notes[key] = nil
        } else {
            // Saving the same text again keeps its original date, so the list order does not change.
            guard notes[key]?.text != cleaned else { return }
            notes[key] = ParagraphNote(guideID: guideID, chapter: chapter, paragraph: paragraph, text: cleaned, updatedAt: date)
        }
        save()
    }

    func removeNote(_ note: ParagraphNote) {
        notes[note.id] = nil
        save()
    }

    /// Newest first; notes saved at the same moment keep a stable order.
    var sortedNotes: [ParagraphNote] {
        notes.values.sorted { lhs, rhs in
            lhs.updatedAt != rhs.updatedAt ? lhs.updatedAt > rhs.updatedAt : lhs.id < rhs.id
        }
    }

    // MARK: - Persistence

    private func restoreUserData() {
        legacyProgress = ((defaults.dictionary(forKey: Keys.legacyProgress) as? [String: Double]) ?? [:])
            .compactMapValues { value in value > 0 ? min(value, 1) : nil }
        completedChapters = decodeEntries(Set<Int>.self, Keys.completedChapters)
        favorites = Set(defaults.stringArray(forKey: Keys.favorites) ?? [])
        quotes = decodeQuotes()
        notes = decodeEntries(ParagraphNote.self, Keys.notes)
        positions = decodeEntries(ReadingPosition.self, Keys.positions)
        readingSeconds = max(defaults.double(forKey: Keys.readingSeconds), 0)
        readingDays = Set(defaults.stringArray(forKey: Keys.readingDays) ?? [])
        lastReadKey = defaults.string(forKey: Keys.lastRead)
    }

    /// Decodes a JSON object one entry at a time, so a single unreadable entry is skipped
    /// instead of dropping the whole dictionary, which the next save would then overwrite.
    private func decodeEntries<Value: Decodable>(_ valueType: Value.Type, _ key: String) -> [String: Value] {
        guard let data = defaults.data(forKey: key),
              let entries = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [:] }
        let decoder = JSONDecoder()
        return entries.compactMapValues { entry in
            guard JSONSerialization.isValidJSONObject(entry),
                  let entryData = try? JSONSerialization.data(withJSONObject: entry) else { return nil }
            return try? decoder.decode(Value.self, from: entryData)
        }
    }

    /// Decodes quotes one at a time: a single unreadable entry must not drop the whole list,
    /// which the next save would then overwrite with an empty one.
    private func decodeQuotes() -> [Quote] {
        guard let data = defaults.data(forKey: Keys.quotes),
              let items = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else { return [] }
        let decoder = JSONDecoder()
        return items.compactMap { item in
            guard JSONSerialization.isValidJSONObject(item),
                  let itemData = try? JSONSerialization.data(withJSONObject: item) else { return nil }
            return try? decoder.decode(Quote.self, from: itemData)
        }
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(completedChapters), forKey: Keys.completedChapters)
        defaults.set(Array(favorites), forKey: Keys.favorites)
        defaults.set(try? JSONEncoder().encode(quotes), forKey: Keys.quotes)
        defaults.set(try? JSONEncoder().encode(notes), forKey: Keys.notes)
        defaults.set(try? JSONEncoder().encode(positions), forKey: Keys.positions)
        defaults.set(readingSeconds, forKey: Keys.readingSeconds)
        defaults.set(Array(readingDays), forKey: Keys.readingDays)
        defaults.set(lastReadKey, forKey: Keys.lastRead)
    }
}
