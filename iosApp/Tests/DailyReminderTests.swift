import XCTest
@testable import Catecismo

final class DailyReminderTests: XCTestCase {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private var newYork: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func moment(_ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    func testFireDatesIncludeTodayWhileTheTimeIsStillAhead() {
        let calendar = newYork
        let now = moment(calendar, 2026, 12, 24, hour: 6)
        let dates = DailyReminder.fireDates(from: now, hour: 8, minute: 0, count: 3, calendar: calendar)
        XCTAssertEqual(dates, [
            moment(calendar, 2026, 12, 24, hour: 8),
            moment(calendar, 2026, 12, 25, hour: 8),
            moment(calendar, 2026, 12, 26, hour: 8),
        ])
    }

    func testFireDatesStartTomorrowAfterTheTimeToday() {
        let calendar = newYork
        let exactlyAtTheTime = moment(calendar, 2026, 12, 24, hour: 8)
        let dates = DailyReminder.fireDates(from: exactlyAtTheTime, hour: 8, minute: 0, count: 2, calendar: calendar)
        XCTAssertEqual(dates, [
            moment(calendar, 2026, 12, 25, hour: 8),
            moment(calendar, 2026, 12, 26, hour: 8),
        ])
    }

    func testFireDatesDefaultToTwoWeeksAhead() {
        let calendar = newYork
        let dates = DailyReminder.fireDates(from: moment(calendar, 2026, 12, 24, hour: 9), hour: 8, minute: 0, calendar: calendar)
        XCTAssertEqual(dates.count, 14)
        XCTAssertEqual(dates.last, moment(calendar, 2027, 1, 7, hour: 8))
    }

    func testFireDatesKeepTheLocalTimeAcrossDaylightSavingTime() {
        // New York moves its clocks forward on 8 March 2026: 8:30 on 7 March is 23 hours before 8:30 on 8 March.
        let calendar = newYork
        let now = moment(calendar, 2026, 3, 7, hour: 12)
        let dates = DailyReminder.fireDates(from: now, hour: 8, minute: 30, count: 3, calendar: calendar)
        XCTAssertEqual(dates, [
            moment(calendar, 2026, 3, 8, hour: 8, minute: 30),
            moment(calendar, 2026, 3, 9, hour: 8, minute: 30),
            moment(calendar, 2026, 3, 10, hour: 8, minute: 30),
        ])
        XCTAssertEqual(dates[0].timeIntervalSince(moment(calendar, 2026, 3, 7, hour: 8, minute: 30)), 23 * 3600)
        XCTAssertEqual(dates[1].timeIntervalSince(dates[0]), 24 * 3600)
    }

    func testPortugueseBodyQuotesTheDaysParagraphAndStaysShort() {
        let calendar = utc
        let today = moment(calendar, 2026, 12, 24)
        let number = Daily.paragraphNumber(on: today, calendar: calendar)
        let longText = String(repeating: "palavra ", count: 80)
        let content = DailyReminder.content(
            for: today,
            guides: [],
            paragraphText: { $0 == number ? "\(number). \(longText)" : nil },
            isPortuguese: true,
            locale: Locale(identifier: "pt-BR"),
            calendar: calendar
        )
        XCTAssertEqual(content.title, "Para hoje")
        XCTAssertTrue(content.body.hasPrefix("§\(number) — "), content.body)
        XCTAssertTrue(content.body.hasSuffix("…"), content.body)
        XCTAssertLessThanOrEqual(content.body.count, 150)
        XCTAssertEqual(content.userInfo["paragraph"] as? Int, number)
    }

    func testPortugueseBodyUsesTheBundledCatechism() throws {
        let guides = try BundleGuideRepository().loadGuides()
        let index = LibrarySearchIndex(guides: guides)
        let paragraphText: (Int) -> String? = { number in
            guard let location = index.location(ofParagraph: number),
                  let guide = guides.first(where: { $0.id == location.guideID }) else { return nil }
            return guide.chapters[location.chapter].paragraphs[location.paragraph]
        }
        let calendar = utc
        let today = moment(calendar, 2026, 12, 24)
        let number = Daily.paragraphNumber(on: today, calendar: calendar)
        let content = DailyReminder.content(
            for: today,
            guides: guides,
            paragraphText: paragraphText,
            isPortuguese: true,
            locale: Locale(identifier: "pt-BR"),
            calendar: calendar
        )
        XCTAssertTrue(content.body.hasPrefix("§\(number) — "), content.body)
        XCTAssertLessThanOrEqual(content.body.count, 150)
        XCTAssertEqual(content.userInfo["paragraph"] as? Int, number)
    }

    func testOtherLanguagesFallBackToAGenericLineWithoutGuides() {
        let calendar = utc
        let content = DailyReminder.content(
            for: moment(calendar, 2026, 12, 24),
            guides: [],
            paragraphText: { _ in "1. Texto da Lei." },
            isPortuguese: false,
            locale: Locale(identifier: "en"),
            calendar: calendar
        )
        XCTAssertEqual(content.title, "For today")
        XCTAssertEqual(content.body, "Take a moment to read and pray.")
        XCTAssertTrue(content.userInfo.isEmpty)
    }

    func testOtherLanguagesUseTheReflectionOfTheDay() throws {
        let guides = try BundleGuideRepository().loadGuides(languageCode: "en")
        let calendar = utc
        let today = moment(calendar, 2026, 12, 24)
        let reflection = try XCTUnwrap(Daily.reflection(on: today, guides: guides, calendar: calendar))
        let content = DailyReminder.content(
            for: today,
            guides: guides,
            paragraphText: { _ in nil },
            isPortuguese: false,
            locale: Locale(identifier: "en"),
            calendar: calendar
        )
        XCTAssertEqual(content.body, reflection.question)
        XCTAssertEqual(content.userInfo["guide"] as? String, reflection.guide.id)
        XCTAssertEqual(content.userInfo["chapter"] as? Int, reflection.chapter)
    }

    func testExcerptCutsOnAWordBoundary() {
        XCTAssertEqual(DailyReminder.excerpt("Deus é amor.  Ele chama\n   todos."), "Deus é amor. Ele chama todos.")
        XCTAssertEqual(DailyReminder.excerpt("uma duas três quatro", limit: 10), "uma duas…")
    }

    func testTappedReminderOpensTheParagraphOrTheGuide() {
        XCTAssertEqual(DailyReminder.route(from: ["paragraph": 27]), Route.paragraph(27))
        XCTAssertEqual(
            DailyReminder.route(from: ["guide": "sinais-da-graca", "chapter": 2]),
            Route.guide("sinais-da-graca", ReadingPosition(chapter: 2, paragraph: 0))
        )
        XCTAssertNil(DailyReminder.route(from: [:]))
    }
}
