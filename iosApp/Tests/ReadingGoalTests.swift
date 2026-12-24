import Combine
import XCTest
@testable import Catecismo

final class ReadingGoalTests: XCTestCase {
    // MARK: - Day keys stay Gregorian

    func testDayKeyIsGregorianWhateverTheDeviceCalendar() {
        let zone = TimeZone(identifier: "America/New_York")!
        let gregorian = makeCalendar(.gregorian, zone: zone)
        let buddhist = makeCalendar(.buddhist, zone: zone)
        let japanese = makeCalendar(.japanese, zone: zone)
        let date = localNoon(in: gregorian, year: 2026, month: 6, day: 14)

        // The same moment is year 2569 in the Buddhist calendar, but the stored key must not change.
        XCTAssertEqual(buddhist.component(.year, from: date), 2569)
        XCTAssertEqual(LibraryViewModel.dayKey(date, calendar: gregorian), "2026-06-14")
        XCTAssertEqual(LibraryViewModel.dayKey(date, calendar: buddhist), "2026-06-14")
        XCTAssertEqual(LibraryViewModel.dayKey(date, calendar: japanese), "2026-06-14")
    }

    func testStreakRecordedWithGregorianKeysCountsOnBuddhistCalendar() {
        let zone = TimeZone(identifier: "America/New_York")!
        let gregorian = makeCalendar(.gregorian, zone: zone)
        let buddhist = makeCalendar(.buddhist, zone: zone)
        let library = makeLibrary(named: #function, readingDays: ["2026-12-20", "2026-12-21", "2026-12-22"])

        XCTAssertEqual(library.streak(on: localNoon(in: gregorian, year: 2026, month: 12, day: 22), calendar: buddhist), 3)
        XCTAssertEqual(
            library.streak(on: localNoon(in: gregorian, year: 2026, month: 12, day: 22), calendar: buddhist),
            library.streak(on: localNoon(in: gregorian, year: 2026, month: 12, day: 22), calendar: gregorian)
        )
        // Nothing is read yet on 23 December, so the streak counts from the day before.
        XCTAssertEqual(library.streak(on: localNoon(in: gregorian, year: 2026, month: 12, day: 23), calendar: buddhist), 3)
        XCTAssertEqual(library.streak(on: localNoon(in: gregorian, year: 2026, month: 12, day: 24), calendar: buddhist), 0)
    }

    // MARK: - One bad entry must not drop the others

    func testOneUnreadablePositionKeepsTheOthers() {
        let defaults = freshDefaults(#function)
        defaults.set(
            Data(#"{"alfa":{"chapter":1,"paragraph":2},"beta":"quebrado","gama":{"chapter":0},"delta":{"chapter":3,"paragraph":0}}"#.utf8),
            forKey: "catecismo.positions"
        )

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(library.positions, [
            "alfa": ReadingPosition(chapter: 1, paragraph: 2),
            "delta": ReadingPosition(chapter: 3, paragraph: 0),
        ])
    }

    func testOneUnreadableCompletedEntryKeepsTheOthers() {
        let defaults = freshDefaults(#function)
        defaults.set(
            Data(#"{"alfa":[0,2],"beta":"quebrado","gama":[1,"dois"],"delta":[3]}"#.utf8),
            forKey: "catecismo.completedChapters"
        )

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(library.completedChapters, ["alfa": Set([0, 2]), "delta": Set([3])])
        XCTAssertEqual(library.completedChapters(for: makeGuide(id: "alfa", chapterCount: 4)), Set([0, 2]))
    }

    // MARK: - Weekly goal

    func testWeekStartsOnSundayWhenFirstWeekdayIsOne() {
        let calendar = utcCalendar(firstWeekday: 1)
        let library = makeLibrary(named: #function, readingDays: ["2026-12-20", "2026-12-21", "2026-12-24", "2026-12-30"])
        let reference = localNoon(in: calendar, year: 2026, month: 12, day: 24)

        let days = library.activeDays(inWeekOf: reference, calendar: calendar)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.map { calendar.component(.day, from: $0.date) }, [20, 21, 22, 23, 24, 25, 26])
        XCTAssertEqual(days.map { $0.isActive }, [true, true, false, false, true, false, false])
        XCTAssertEqual(library.activeDayCount(inWeekOf: reference, calendar: calendar), 3)
    }

    func testWeekStartsOnMondayWhenFirstWeekdayIsTwo() {
        let calendar = utcCalendar(firstWeekday: 2)
        let library = makeLibrary(named: #function, readingDays: ["2026-12-20", "2026-12-21", "2026-12-24", "2026-12-30"])
        let reference = localNoon(in: calendar, year: 2026, month: 12, day: 24)

        let days = library.activeDays(inWeekOf: reference, calendar: calendar)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.map { calendar.component(.day, from: $0.date) }, [21, 22, 23, 24, 25, 26, 27])
        XCTAssertEqual(days.map { $0.isActive }, [true, false, false, true, false, false, false])
        XCTAssertEqual(library.activeDayCount(inWeekOf: reference, calendar: calendar), 2)
    }

    func testWeekWithoutReadingHasNoActiveDays() {
        let calendar = utcCalendar(firstWeekday: 2)
        let library = makeLibrary(named: #function, readingDays: [])
        XCTAssertEqual(library.activeDayCount(inWeekOf: localNoon(in: calendar, year: 2026, month: 12, day: 24), calendar: calendar), 0)
    }

    func testCatechismProgressIsZeroWithoutGuides() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        XCTAssertTrue(library.guides.isEmpty)
        let progress = library.catechismProgress
        XCTAssertEqual(progress.completed, 0)
        XCTAssertEqual(progress.total, 0)
    }

    func testCatechismProgressCountsSectionsOfTheFourParts() throws {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        let loaded = expectation(description: "content loaded")
        let cancellable = library.$loadState.sink { state in
            if state == .loaded { loaded.fulfill() }
        }
        library.load(languageCode: "pt-BR")
        wait(for: [loaded], timeout: 20)
        cancellable.cancel()

        let parts = library.guides.filter(\.isCatechism)
        XCTAssertEqual(parts.count, 4)
        XCTAssertEqual(library.catechismProgress.total, parts.reduce(0) { $0 + $1.chapterCount })
        XCTAssertEqual(library.catechismProgress.completed, 0)

        library.completeChapter(at: 0, in: parts[0])
        library.completeChapter(at: 0, in: parts[3])
        // Other guides do not count towards the Catechism.
        let other = try XCTUnwrap(library.guides.first { !$0.isCatechism })
        library.completeChapter(at: 0, in: other)
        XCTAssertEqual(library.catechismProgress.completed, 2)
    }

    // MARK: - Helpers

    private func makeCalendar(_ identifier: Calendar.Identifier, zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = zone
        return calendar
    }

    private func utcCalendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func localNoon(in calendar: Calendar, year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func makeLibrary(named name: String, readingDays: [String]) -> LibraryViewModel {
        let defaults = freshDefaults(name)
        defaults.set(readingDays, forKey: "catecismo.readingDays")
        return LibraryViewModel(defaults: defaults)
    }

    private func freshDefaults(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func makeGuide(id: String, chapterCount: Int) -> Guide {
        Guide(
            id: id, title: "Guia", author: "Equipe", year: 2026,
            category: "Tema", description: "Resumo", context: "Contexto",
            chapters: (0..<chapterCount).map { Chapter(title: "Capítulo \($0 + 1)", paragraphs: ["Texto"]) },
            sourceURL: "https://example.invalid"
        )
    }
}
