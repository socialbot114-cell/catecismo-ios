import AVFoundation
import Combine
import XCTest
@testable import Catecismo

private let languages = ["pt-BR", "en", "es", "fr"]

final class ContentTests: XCTestCase {
    private let repository = BundleGuideRepository()

    func testEveryLanguageHasTheSameCompleteGuides() throws {
        let portuguese = try repository.loadGuides().filter { !$0.isCatechism }
        XCTAssertEqual(portuguese.map(\.id), BundleGuideRepository.guideIDs)

        for language in languages {
            let guides = try repository.loadGuides(languageCode: language).filter { !$0.isCatechism }
            XCTAssertEqual(guides.map(\.id), portuguese.map(\.id), language)
            for (guide, original) in zip(guides, portuguese) {
                XCTAssertEqual(guide.contentLanguage, language)
                XCTAssertEqual(guide.chapterCount, 6, "\(guide.id) \(language)")
                XCTAssertEqual(guide.chapters.map(\.paragraphs.count), original.chapters.map(\.paragraphs.count), "\(guide.id) \(language)")
                XCTAssertTrue(guide.chapters.allSatisfy { $0.reflectionQuestions?.count == 2 }, "\(guide.id) \(language)")
            }
        }
    }

    func testCatechismIsCompleteAndSharedByEveryLanguage() throws {
        let portuguese = try repository.loadGuides().filter(\.isCatechism)
        let numbers = portuguese.flatMap(\.chapters).flatMap(\.paragraphs).map { CatechismText.number(of: $0) }
        XCTAssertEqual(numbers, CatechismText.validNumbers.map { Optional($0) })

        for language in languages.dropFirst() {
            let parts = try repository.loadGuides(languageCode: language).filter(\.isCatechism)
            XCTAssertEqual(parts.map(\.chapters), portuguese.map(\.chapters))
            XCTAssertEqual(parts.map(\.contentLanguage), Array(repeating: "pt-BR", count: 4))
            XCTAssertNotEqual(parts.map(\.title), portuguese.map(\.title), "Part titles should be translated in \(language)")
        }
    }

    /// Versions before 2.0.0 lost the end of these paragraphs while reading the source PDF.
    func testPreviouslyTruncatedParagraphsAreWhole() throws {
        let paragraphs = try repository.loadGuides().filter(\.isCatechism).flatMap(\.chapters).flatMap(\.paragraphs)
        func paragraph(_ number: Int) -> String { paragraphs[number - 1] }
        XCTAssertTrue(paragraph(745).hasSuffix("Encarnação"))
        XCTAssertTrue(paragraph(985).hasSuffix("Espírito Santo"))
        XCTAssertTrue(paragraph(1082).hasSuffix("Espírito Santo"))
        XCTAssertTrue(paragraph(184).contains("Credo Niceno-Constantinopolitano\nCreio em um só Deus"))
        XCTAssertTrue(paragraph(2051).contains("Fórmula Catequética\nPrimeiro"))
    }

    func testPrayerBooksMatchAcrossLanguages() throws {
        let portuguese = try repository.loadPrayerBook()
        for language in languages {
            let book = try repository.loadPrayerBook(languageCode: language)
            XCTAssertEqual(book.prayers.map(\.id), portuguese.prayers.map(\.id), language)
            XCTAssertTrue(book.prayers.allSatisfy { !$0.title.isEmpty && !$0.paragraphs.isEmpty })
            XCTAssertEqual(book.mysteries.map(\.id), ["joyful", "sorrowful", "glorious", "luminous"])
            XCTAssertTrue(book.mysteries.allSatisfy { $0.items.count == Rosary.decades })
            for step in Rosary.steps() {
                XCTAssertNotNil(book.prayer(step.prayerID), "\(step.prayerID) \(language)")
            }
        }
    }

    func testDailyParagraphsExist() throws {
        let index = LibrarySearchIndex(guides: try repository.loadGuides())
        for number in Daily.paragraphs {
            XCTAssertNotNil(index.location(ofParagraph: number), "§\(number)")
        }
    }

    func testInterfaceStringsExistForEveryLanguage() {
        XCTAssertEqual(L10n.string("Início", Locale(identifier: "pt-BR")), "Início")
        XCTAssertEqual(L10n.string("Início", Locale(identifier: "en")), "Home")
        XCTAssertEqual(L10n.string("Início", Locale(identifier: "es")), "Inicio")
        XCTAssertEqual(L10n.string("Início", Locale(identifier: "fr")), "Accueil")
        XCTAssertEqual(L10n.format("Parágrafo %lld de %lld", Locale(identifier: "en"), 2, 5), "Paragraph 2 of 5")
    }

    func testAppLanguageMapsDeviceRegionToSupportedContent() {
        XCTAssertEqual(AppLanguage.contentTag(for: Locale(identifier: "en-GB")), "en")
        XCTAssertEqual(AppLanguage.contentTag(for: Locale(identifier: "es-MX")), "es")
        XCTAssertEqual(AppLanguage.contentTag(for: Locale(identifier: "fr-CA")), "fr")
        XCTAssertEqual(AppLanguage.contentTag(for: Locale(identifier: "pt-PT")), "pt-BR")
        XCTAssertEqual(AppLanguage.contentTag(for: Locale(identifier: "de-DE")), "pt-BR")
    }
}

final class CatechismTextTests: XCTestCase {
    func testNumberAndRelatedParagraphs() {
        let paragraph = "27. O desejo de Deus:\n(Parágrafos relacionados 355,1701,1718)\nO aspecto mais sublime."
        XCTAssertEqual(CatechismText.number(of: paragraph), 27)
        XCTAssertEqual(CatechismText.relatedNumbers(in: paragraph), [355, 1701, 1718])
        XCTAssertEqual(CatechismText.displayText(of: paragraph), "O desejo de Deus:\n\nO aspecto mais sublime.")
        XCTAssertNil(CatechismText.number(of: "Texto sem número. Fim."))
    }

    func testGuideCitations() {
        let references = CatechismText.citedReferences(in: "A busca aponta para Deus (cf. §§27-30, 50) e §958.")
        XCTAssertEqual(references, [
            ParagraphReference(start: 27, end: 30),
            ParagraphReference(start: 50),
            ParagraphReference(start: 958),
        ])
        XCTAssertEqual(references.first?.label, "§§27–30")
    }
}

final class DevotionTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12))!
    }

    func testRosaryOrder() {
        let steps = Rosary.steps()
        XCTAssertEqual(steps.count, 74)
        XCTAssertEqual(steps.filter { $0.prayerID == "hail-mary" }.count, 53)
        XCTAssertEqual(steps.filter(\.announcesMystery).compactMap(\.decade), [0, 1, 2, 3, 4])
        XCTAssertEqual(steps.first?.prayerID, "sign-of-cross")
    }

    func testEveryDecadeHasTenNumberedHailMarys() {
        let steps = Rosary.steps()
        for decade in 0..<Rosary.decades {
            let beads = steps.filter { $0.decade == decade && $0.prayerID == "hail-mary" }
            XCTAssertEqual(beads.compactMap(\.bead), Array(1...10), "decade \(decade + 1)")
            XCTAssertTrue(beads.allSatisfy { $0.beadCount == 10 }, "decade \(decade + 1)")
        }
    }

    func testDailyContentStaysTheSameDuringTheDay() {
        // The day's paragraph must not change between morning and night.
        let morning = day(7).addingTimeInterval(-5 * 3600)
        let night = day(7).addingTimeInterval(11 * 3600)
        XCTAssertEqual(Daily.paragraphNumber(on: morning, calendar: calendar), Daily.paragraphNumber(on: night, calendar: calendar))
    }

    func testMysteriesFollowTheWeek() {
        // 7 December 2026 is a Monday.
        let expected = ["joyful", "sorrowful", "glorious", "luminous", "sorrowful", "joyful", "glorious"]
        XCTAssertEqual((7...13).map { Rosary.mysterySetID(on: day($0), calendar: calendar) }, expected)
    }

    func testDailyContentChangesFromDayToDay() throws {
        XCTAssertNotEqual(
            Daily.paragraphNumber(on: day(7), calendar: calendar),
            Daily.paragraphNumber(on: day(8), calendar: calendar)
        )
        let guides = try BundleGuideRepository().loadGuides()
        let first = try XCTUnwrap(Daily.reflection(on: day(7), guides: guides, calendar: calendar))
        let second = try XCTUnwrap(Daily.reflection(on: day(8), guides: guides, calendar: calendar))
        XCTAssertNotEqual(first.guide.id, second.guide.id)
    }
}

final class LibraryStoreTests: XCTestCase {
    func testNewReaderHasNoProgress() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        XCTAssertTrue(library.completedChapters.isEmpty)
        XCTAssertEqual(library.completion(for: makeGuide(chapterCount: 6)), 0)
        XCTAssertEqual(library.streak(), 0)
    }

    func testProgressCountsOnlyCompletedChapters() {
        let defaults = freshDefaults(#function)
        let library = LibraryViewModel(defaults: defaults)
        let guide = makeGuide(chapterCount: 4)

        library.completeChapter(at: 3, in: guide)
        library.completeChapter(at: 3, in: guide)
        library.completeChapter(at: 9, in: guide)

        XCTAssertEqual(library.completion(for: guide), 0.25)
        XCTAssertEqual(LibraryViewModel(defaults: defaults).completedChapters(for: guide), [3])
    }

    func testProgressFromEarlierVersionsIsKept() {
        let defaults = freshDefaults(#function)
        defaults.set(["teste": 0.5, "teste@en": 1.0], forKey: "catecismo.progress")
        let library = LibraryViewModel(defaults: defaults)

        XCTAssertEqual(library.completedChapters(for: makeGuide(chapterCount: 6)), [0, 1, 2])
        // Translated guides had two chapters, so finishing both is a third of the six they have now.
        var english = makeGuide(chapterCount: 6)
        english.contentLanguage = "en"
        XCTAssertEqual(library.completedChapters(for: english), [0, 1])
    }

    func testProgressIsTrackedPerTextEdition() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        let portuguese = makeGuide(chapterCount: 2)
        var english = portuguese
        english.contentLanguage = "en"

        library.completeChapter(at: 0, in: english)

        XCTAssertEqual(library.completion(for: english), 0.5)
        XCTAssertEqual(library.completion(for: portuguese), 0)
    }

    func testStreakCountsConsecutiveDays() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        let calendar = Calendar.current
        let today = Date()
        for offset in [1, 2, 3, 5] {
            library.markActiveDay(calendar.date(byAdding: .day, value: -offset, to: today)!)
        }
        XCTAssertEqual(library.streak(on: today), 3)
        library.markActiveDay(today)
        XCTAssertEqual(library.streak(on: today), 4)
    }

    func testStreakCrossesSpringForwardInNewYork() {
        // On 8 March 2026 New York clocks jump from 02:00 to 03:00, so that day is 23 hours long.
        let calendar = newYork
        let defaults = freshDefaults(#function)
        defaults.set(["2026-03-06", "2026-03-07", "2026-03-08", "2026-03-09"], forKey: "catecismo.readingDays")
        let library = LibraryViewModel(defaults: defaults)

        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 3, 8), calendar: calendar), 3)
        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 3, 9, hour: 0, minute: 30), calendar: calendar), 4)
        // Nothing is read yet today, so the streak counts from yesterday.
        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 3, 10), calendar: calendar), 4)
        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 3, 11), calendar: calendar), 0)
    }

    func testStreakCrossesFallBackInNewYork() {
        // On 1 November 2026 New York clocks go back from 02:00 to 01:00, so that day is 25 hours long.
        let calendar = newYork
        let defaults = freshDefaults(#function)
        defaults.set(["2026-10-29", "2026-10-30", "2026-10-31", "2026-11-01"], forKey: "catecismo.readingDays")
        let library = LibraryViewModel(defaults: defaults)

        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 11, 1), calendar: calendar), 4)
        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 11, 2), calendar: calendar), 4)
        XCTAssertEqual(library.streak(on: localDate(calendar, 2026, 11, 3), calendar: calendar), 0)
    }

    func testDayKeyUsesLocalDayAroundDaylightSavingChanges() {
        let calendar = newYork
        XCTAssertEqual(LibraryViewModel.dayKey(localDate(calendar, 2026, 3, 8, hour: 0, minute: 30), calendar: calendar), "2026-03-08")
        XCTAssertEqual(LibraryViewModel.dayKey(localDate(calendar, 2026, 3, 8, hour: 23, minute: 59), calendar: calendar), "2026-03-08")
        XCTAssertEqual(LibraryViewModel.dayKey(localDate(calendar, 2026, 11, 1, hour: 23, minute: 59), calendar: calendar), "2026-11-01")
    }

    func testLateEveningAndEarlyMorningAreDifferentLocalDays() {
        let calendar = newYork
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let lateSunday = localDate(calendar, 2026, 6, 14, hour: 23, minute: 59)
        let earlyMonday = localDate(calendar, 2026, 6, 15, hour: 0, minute: 1)

        XCTAssertEqual(calendar.dateComponents([.minute], from: lateSunday, to: earlyMonday).minute, 2)
        XCTAssertEqual(LibraryViewModel.dayKey(lateSunday, calendar: calendar), "2026-06-14")
        XCTAssertEqual(LibraryViewModel.dayKey(earlyMonday, calendar: calendar), "2026-06-15")
        // In UTC both moments fall on 15 June, so the store must key days by local date.
        XCTAssertEqual(LibraryViewModel.dayKey(lateSunday, calendar: utc), LibraryViewModel.dayKey(earlyMonday, calendar: utc))
    }

    func testTwoActivitiesOnTheSameDayCountOnce() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let morning = calendar.date(byAdding: .hour, value: 9, to: startOfToday)!
        let evening = calendar.date(byAdding: .hour, value: 21, to: startOfToday)!

        library.markActiveDay(morning)
        library.completeChapter(at: 0, in: makeGuide(chapterCount: 3), on: evening)
        library.addReadingTime(120, on: evening)

        XCTAssertEqual(library.readingDays.count, 1)
        XCTAssertEqual(library.streak(on: evening), 1)
    }

    func testReadingPositionPersistsAndIsClamped() {
        let defaults = freshDefaults(#function)
        let guide = makeGuide(chapterCount: 3)
        LibraryViewModel(defaults: defaults).savePosition(ReadingPosition(chapter: 2, paragraph: 40), for: guide)

        let restored = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(restored.position(for: guide), ReadingPosition(chapter: 2, paragraph: 0))
        XCTAssertEqual(restored.lastReadKey, guide.storageKey)
        restored.savePosition(ReadingPosition(chapter: 9, paragraph: 0), for: guide)
        XCTAssertEqual(restored.position(for: guide)?.chapter, 2)
    }

    func testQuotesAreNotDuplicated() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        XCTAssertTrue(library.addQuote(guideID: "teste", text: "Texto", chapterIndex: 1, paragraphIndex: 0))
        XCTAssertFalse(library.addQuote(guideID: "teste", text: "Texto", chapterIndex: 1, paragraphIndex: 0))
        XCTAssertEqual(library.quotes.first?.chapterIndex, 1)
        library.removeQuote(guideID: "teste", text: "Texto")
        XCTAssertTrue(library.quotes.isEmpty)
    }

    func testCatechismQuotesSurviveTextCorrections() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.addQuote(guideID: "catecismo-parte-1", text: "985. Texto antigo incompleto")
        XCTAssertTrue(library.hasQuote(guideID: "catecismo-parte-1", text: "985. Texto antigo incompleto, agora inteiro."))
        XCTAssertFalse(library.hasQuote(guideID: "catecismo-parte-1", text: "986. Outro parágrafo."))
    }

    func testQuotesSavedByEarlierVersionsStillDecode() throws {
        let json = #"[{"id":"q","guideID":"guia","text":"Uma frase","date":0}]"#.data(using: .utf8)!
        let quotes = try JSONDecoder().decode([Quote].self, from: json)
        XCTAssertEqual(quotes.first?.text, "Uma frase")
        XCTAssertNil(quotes.first?.chapterIndex)
    }

    func testReadingTimeIsMeasuredAndCapped() {
        let defaults = freshDefaults(#function)
        let library = LibraryViewModel(defaults: defaults)
        library.addReadingTime(150)
        library.addReadingTime(0.2)
        XCTAssertEqual(library.readingMinutes, 2)
        library.addReadingTime(24 * 60 * 60)
        XCTAssertEqual(LibraryViewModel(defaults: defaults).readingMinutes, 2 + 120)
    }

    func testLoadPublishesContentAsynchronously() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        let loaded = expectation(description: "content loaded")
        let cancellable = library.$loadState.sink { state in
            if state == .loaded { loaded.fulfill() }
        }
        library.load(languageCode: "pt-BR")
        wait(for: [loaded], timeout: 20)
        cancellable.cancel()
        XCTAssertEqual(library.guides.count, 13)
        XCTAssertEqual(library.prayerBook.prayers.count, 12)
        XCTAssertEqual(library.location(ofParagraph: 2217)?.guide.id, "catecismo-parte-3")
    }

    func testRelaunchRestoresUserDataWrittenInStoredFormat() {
        let defaults = freshDefaults(#function)
        let guide = makeGuide(chapterCount: 4)
        defaults.set(Data(#"{"teste":[0,2]}"#.utf8), forKey: "catecismo.completedChapters")
        defaults.set(["teste"], forKey: "catecismo.favorites")
        defaults.set(Data(#"[{"id":"q1","guideID":"teste","text":"Uma frase","date":0,"chapterIndex":1,"paragraphIndex":0}]"#.utf8), forKey: "catecismo.quotes")
        defaults.set(Data(#"{"teste":{"chapter":2,"paragraph":0}}"#.utf8), forKey: "catecismo.positions")
        defaults.set(180.0, forKey: "catecismo.readingSeconds")
        defaults.set(["2026-12-20", "2026-12-21"], forKey: "catecismo.readingDays")
        defaults.set("teste", forKey: "catecismo.lastRead")

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(library.completedChapters(for: guide), [0, 2])
        XCTAssertEqual(library.completion(for: guide), 0.5)
        XCTAssertTrue(library.isFavorite("teste"))
        XCTAssertEqual(library.quotes.map(\.id), ["q1"])
        XCTAssertTrue(library.hasQuote(guideID: "teste", text: "Uma frase"))
        XCTAssertEqual(library.position(for: guide), ReadingPosition(chapter: 2, paragraph: 0))
        XCTAssertEqual(library.readingMinutes, 3)
        XCTAssertEqual(library.readingDays, ["2026-12-20", "2026-12-21"])
        XCTAssertEqual(library.lastReadKey, "teste")
    }

    func testFirstLaunchHasNoUserData() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        XCTAssertTrue(library.favorites.isEmpty)
        XCTAssertTrue(library.quotes.isEmpty)
        XCTAssertTrue(library.positions.isEmpty)
        XCTAssertTrue(library.readingDays.isEmpty)
        XCTAssertNil(library.lastReadKey)
        XCTAssertNil(library.continueReadingGuide)
        XCTAssertEqual(library.startedGuideCount, 0)
        XCTAssertEqual(library.readingMinutes, 0)
    }

    /// Bad data under one key must neither crash nor stop the other keys from loading.
    func testCorruptUserDataFallsBackFieldByField() {
        let defaults = freshDefaults(#function)
        defaults.set(Data([0xFF, 0x00, 0x7B, 0x80]), forKey: "catecismo.completedChapters")
        defaults.set(Data(#"{"quotes":[]}"#.utf8), forKey: "catecismo.quotes")
        defaults.set(Data(#"["teste"]"#.utf8), forKey: "catecismo.positions")
        defaults.set("2026-12-21", forKey: "catecismo.readingDays")
        defaults.set("oops", forKey: "catecismo.progress")
        defaults.set(-300.0, forKey: "catecismo.readingSeconds")
        defaults.set(["teste"], forKey: "catecismo.favorites")

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertTrue(library.completedChapters.isEmpty)
        XCTAssertTrue(library.completedChapters(for: makeGuide(chapterCount: 6)).isEmpty)
        XCTAssertTrue(library.quotes.isEmpty)
        XCTAssertTrue(library.positions.isEmpty)
        XCTAssertTrue(library.readingDays.isEmpty)
        XCTAssertEqual(library.readingMinutes, 0)
        XCTAssertEqual(library.streak(), 0)
        XCTAssertTrue(library.isFavorite("teste"))
    }

    func testOneUnreadableQuoteKeepsTheOthers() {
        let defaults = freshDefaults(#function)
        defaults.set(Data(#"[{"id":"q1","guideID":"teste","text":"Uma frase","date":0},{"id":"q2","text":"sem guia"},7,{"id":"q3","guideID":"teste","text":"Outra frase","date":0}]"#.utf8), forKey: "catecismo.quotes")

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(library.quotes.map(\.id), ["q1", "q3"])
        XCTAssertTrue(library.hasQuote(guideID: "teste", text: "Outra frase"))
    }

    func testLegacyProgressOutsideZeroToOneIsClamped() {
        let defaults = freshDefaults(#function)
        defaults.set(["teste": 4.0, "teste@en": -1.0], forKey: "catecismo.progress")
        let library = LibraryViewModel(defaults: defaults)

        XCTAssertEqual(library.completedChapters(for: makeGuide(chapterCount: 6)), [0, 1, 2, 3, 4, 5])
        var english = makeGuide(chapterCount: 6)
        english.contentLanguage = "en"
        XCTAssertTrue(library.completedChapters(for: english).isEmpty)
    }

    private var newYork: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func localDate(_ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func freshDefaults(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func makeGuide(chapterCount: Int) -> Guide {
        Guide(
            id: "teste", title: "Guia", author: "Equipe", year: 2026,
            category: "Tema", description: "Resumo", context: "Contexto",
            chapters: (0..<chapterCount).map { Chapter(title: "Capítulo \($0 + 1)", paragraphs: ["Texto"]) },
            sourceURL: "https://example.invalid"
        )
    }
}

final class SearchTests: XCTestCase {
    private static var index: LibrarySearchIndex!
    private static var guides: [Guide] = []

    override class func setUp() {
        guides = (try? BundleGuideRepository().loadGuides()) ?? []
        index = LibrarySearchIndex(guides: guides)
    }

    func testSearchIgnoresAccentsAndFindsParagraphs() {
        let results = Self.index.search("oracao")
        XCTAssertTrue(results.guideIDs.contains("escola-da-oracao"))
        XCTAssertFalse(results.hits.isEmpty)
        XCTAssertLessThanOrEqual(results.hits.count, LibrarySearchIndex.maxHits)
    }

    func testEveryWordMustMatchInAnyOrder() throws {
        let hit = try XCTUnwrap(Self.index.search("ressuscitado Batismo perdão pecados").hits.first)
        XCTAssertTrue(hit.guideID.hasPrefix("catecismo-") || !hit.snippet.isEmpty)
        XCTAssertTrue(Self.index.search("batismo xyzxyz").isEmpty)
    }

    func testSearchFindsReflectionQuestions() {
        XCTAssertTrue(Self.index.search("resultado imediato").guideIDs.contains("esperanca-que-sustenta"))
    }

    func testSearchJumpsToCatechismParagraphNumber() throws {
        for query in ["§2217", "§ 2217", "2217"] {
            let hit = try XCTUnwrap(Self.index.search(query).hits.first, query)
            let guide = try XCTUnwrap(Self.guides.first { $0.id == hit.guideID })
            XCTAssertTrue(guide.chapters[hit.chapterIndex].paragraphs[hit.paragraphIndex].hasPrefix("2217."), query)
        }
        XCTAssertNil(LibrarySearchIndex.requestedParagraphNumber(in: "Parte III"))
    }

    func testSnippetIsCenteredOnMatch() {
        let text = String(repeating: "a ", count: 200) + "graça" + String(repeating: " b", count: 200)
        let snippet = LibrarySearchIndex.snippet(of: text, around: "graca", radius: 20)
        XCTAssertTrue(snippet.contains("graça"))
        XCTAssertTrue(snippet.hasPrefix("…") && snippet.hasSuffix("…"))
    }
}

final class SpeechTests: XCTestCase {
    func testSpeechRatesStayWithinSynthesizerLimits() {
        for rate in SpeechRate.allCases {
            XCTAssertGreaterThanOrEqual(rate.utteranceRate, AVSpeechUtteranceMinimumSpeechRate)
            XCTAssertLessThanOrEqual(rate.utteranceRate, AVSpeechUtteranceMaximumSpeechRate)
        }
    }

    func testSpeechReaderUsesTextLanguageVoices() {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let reader = SpeechReader(defaults: defaults)
        reader.setLanguage("en")
        XCTAssertEqual(reader.languageTag, "en")
        reader.setLanguage("pt-BR")
        XCTAssertEqual(reader.languageTag, "pt-BR")
        XCTAssertTrue(reader.voices.allSatisfy { $0.language.lowercased().hasPrefix("pt") })
    }

    func testSpeedIsStoredAsMultiplierAndRestored() {
        let defaults = freshDefaults(#function)
        SpeechReader(defaults: defaults).setRate(.faster)
        XCTAssertEqual(defaults.double(forKey: "catecismo.voice.rate"), 1.4)
        XCTAssertEqual(SpeechReader(defaults: defaults).rate, .faster)
    }

    func testUnknownSpeedFallsBackToNormal() {
        let defaults = freshDefaults(#function)
        XCTAssertEqual(SpeechReader(defaults: defaults).rate, .normal)
        defaults.set(0.5, forKey: "catecismo.voice.rate")
        XCTAssertEqual(SpeechReader(defaults: defaults).rate, .normal)
        defaults.set("depressa", forKey: "catecismo.voice.rate")
        XCTAssertEqual(SpeechReader(defaults: defaults).rate, .normal)
    }

    func testLegacyVoiceNameThatIsNotInstalledIsIgnored() {
        let defaults = freshDefaults(#function)
        defaults.set("Voz que não existe", forKey: "catecismo.voice")
        let reader = SpeechReader(defaults: defaults)
        XCTAssertNil(reader.selectedVoiceIdentifier)
        XCTAssertNil(reader.selectedVoiceName)
    }

    func testUseDefaultVoiceForgetsPortugueseLegacyVoice() {
        let defaults = freshDefaults(#function)
        defaults.set("Voz antiga", forKey: "catecismo.voice")
        defaults.set("voz-inexistente", forKey: "catecismo.voice.pt-BR")
        let reader = SpeechReader(defaults: defaults)
        reader.useDefaultVoice()
        XCTAssertNil(defaults.string(forKey: "catecismo.voice"))
        XCTAssertNil(defaults.string(forKey: "catecismo.voice.pt-BR"))
        XCTAssertNil(reader.selectedVoiceIdentifier)
    }

    func testUseDefaultVoiceOnlyForgetsTheCurrentLanguage() {
        let defaults = freshDefaults(#function)
        defaults.set("Voz antiga", forKey: "catecismo.voice")
        defaults.set("voz-inexistente", forKey: "catecismo.voice.en")
        let reader = SpeechReader(defaults: defaults)
        reader.setLanguage("en")
        reader.useDefaultVoice()
        XCTAssertNil(defaults.string(forKey: "catecismo.voice.en"))
        XCTAssertEqual(defaults.string(forKey: "catecismo.voice"), "Voz antiga")
    }

    private func freshDefaults(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
