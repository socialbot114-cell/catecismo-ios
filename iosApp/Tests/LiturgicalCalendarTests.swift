import XCTest
@testable import Catecismo

final class LiturgicalCalendarTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
        return calendar
    }

    /// Noon keeps each date away from midnight, where the calendar day changes.
    private func date(_ year: Int, _ month: Int, _ day: Int, plus days: Int = 0) -> Date {
        let noon = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        return calendar.date(byAdding: .day, value: days, to: noon)!
    }

    private func liturgical(_ year: Int, _ month: Int, _ day: Int, plus days: Int = 0) -> LiturgicalDay {
        LiturgicalCalendar.day(for: date(year, month, day, plus: days), calendar: calendar)
    }

    private func components(_ year: Int, _ month: Int, _ day: Int) -> DateComponents {
        DateComponents(year: year, month: month, day: day)
    }

    func testEasterSunday() {
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2024), components(2024, 3, 31))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2025), components(2025, 4, 20))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2026), components(2026, 4, 5))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2027), components(2027, 3, 28))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2028), components(2028, 4, 16))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2029), components(2029, 4, 1))
        XCTAssertEqual(LiturgicalCalendar.easter(year: 2030), components(2030, 4, 21))
    }

    func testAshWednesdayStartsLentAndPentecostEndsEasterTime() {
        XCTAssertEqual(liturgical(2026, 2, 18), LiturgicalDay(season: .lent, color: .violet, week: nil, specialKey: "Quarta-feira de Cinzas"))
        XCTAssertEqual(liturgical(2027, 2, 10).specialKey, "Quarta-feira de Cinzas")
        XCTAssertEqual(liturgical(2026, 2, 17).season, .ordinaryTime)
        XCTAssertEqual(liturgical(2026, 5, 24), LiturgicalDay(season: .easter, color: .red, week: 8, specialKey: "Pentecostes"))
        XCTAssertEqual(liturgical(2026, 5, 25).season, .ordinaryTime)
    }

    func testFirstSundayOfAdventAndTheSaturdayBeforeIt() {
        let firstSundays: [(Int, Int, Int)] = [(2025, 11, 30), (2026, 11, 29), (2027, 11, 28), (2028, 12, 3), (2029, 12, 2), (2030, 12, 1)]
        for (year, month, day) in firstSundays {
            XCTAssertEqual(liturgical(year, month, day), LiturgicalDay(season: .advent, color: .violet, week: 1, specialKey: nil), "\(year)")
            XCTAssertEqual(liturgical(year, month, day, plus: -1), LiturgicalDay(season: .ordinaryTime, color: .green, week: 34, specialKey: nil), "\(year)")
        }
    }

    func testBaptismOfTheLordEndsChristmasTime() {
        XCTAssertEqual(liturgical(2026, 12, 25), LiturgicalDay(season: .christmas, color: .white, week: nil, specialKey: "Natal do Senhor"))
        XCTAssertEqual(liturgical(2026, 1, 6).specialKey, "Epifania do Senhor")
        XCTAssertEqual(liturgical(2026, 12, 27).specialKey, "Oitava do Natal")
        XCTAssertEqual(liturgical(2026, 12, 31).specialKey, "Oitava do Natal")
        XCTAssertEqual(liturgical(2027, 1, 1).specialKey, "Santa Maria, Mãe de Deus")
        XCTAssertNil(liturgical(2027, 1, 2).specialKey)
        XCTAssertEqual(liturgical(2026, 1, 11), LiturgicalDay(season: .christmas, color: .white, week: nil, specialKey: "Batismo do Senhor"))
        XCTAssertEqual(liturgical(2026, 1, 12), LiturgicalDay(season: .ordinaryTime, color: .green, week: 1, specialKey: nil))
        XCTAssertEqual(liturgical(2027, 1, 10).specialKey, "Batismo do Senhor")
        XCTAssertEqual(liturgical(2027, 1, 11).season, .ordinaryTime)
    }

    func testAdventAndChristmasBoundaries() {
        XCTAssertEqual(liturgical(2026, 11, 28).season, .ordinaryTime)
        XCTAssertEqual(liturgical(2026, 11, 29).season, .advent)
        XCTAssertEqual(liturgical(2026, 12, 24).season, .advent)
        XCTAssertEqual(liturgical(2026, 12, 25).season, .christmas)
    }

    func testLentAndTriduumBoundaries() {
        XCTAssertEqual(liturgical(2026, 2, 17).season, .ordinaryTime)
        XCTAssertEqual(liturgical(2026, 2, 18).season, .lent)
        XCTAssertEqual(liturgical(2026, 4, 1).season, .lent)           // Wednesday of Holy Week
        XCTAssertEqual(liturgical(2026, 4, 2).season, .paschalTriduum) // Holy Thursday
        XCTAssertEqual(liturgical(2026, 4, 4).season, .paschalTriduum) // Holy Saturday
        XCTAssertEqual(liturgical(2026, 4, 5).season, .easter)
    }

    func testLentAndTriduumBoundariesIn2027() {
        XCTAssertEqual(liturgical(2027, 2, 9).season, .ordinaryTime)
        XCTAssertEqual(liturgical(2027, 2, 10).season, .lent)
        XCTAssertEqual(liturgical(2027, 3, 24).season, .lent)
        XCTAssertEqual(liturgical(2027, 3, 25).season, .paschalTriduum)
        XCTAssertEqual(liturgical(2027, 3, 28).season, .easter)
    }

    func testEasterTimeEndsAtPentecost() {
        XCTAssertEqual(liturgical(2026, 5, 24).season, .easter)
        XCTAssertEqual(liturgical(2026, 5, 25).season, .ordinaryTime)
    }

    func testSpecialSundaysChangeOnlyTheColour() {
        XCTAssertEqual(liturgical(2026, 12, 13), LiturgicalDay(season: .advent, color: .rose, week: 3, specialKey: nil))
        XCTAssertEqual(liturgical(2026, 12, 12).color, .violet)
        XCTAssertEqual(liturgical(2026, 3, 15), LiturgicalDay(season: .lent, color: .rose, week: 4, specialKey: nil))
        XCTAssertEqual(liturgical(2026, 3, 14).color, .violet)
        XCTAssertEqual(liturgical(2026, 3, 29), LiturgicalDay(season: .lent, color: .red, week: nil, specialKey: "Domingo de Ramos"))
        XCTAssertEqual(liturgical(2026, 4, 3).color, .red)
        XCTAssertEqual(liturgical(2026, 4, 2).color, .white) // Holy Thursday
        XCTAssertEqual(liturgical(2026, 4, 4).color, .violet) // Holy Saturday
    }

    func testOrdinaryTimeWeeks() {
        XCTAssertEqual(liturgical(2026, 1, 12).week, 1)
        XCTAssertEqual(liturgical(2026, 1, 18).week, 2)
        XCTAssertEqual(liturgical(2026, 2, 17).week, 6)
        XCTAssertEqual(liturgical(2026, 5, 25).week, 8)
        XCTAssertEqual(liturgical(2026, 6, 1).week, 9)
        XCTAssertEqual(liturgical(2026, 11, 28).week, 34)
    }

    func testWeeksOfAdventLentAndEaster() {
        XCTAssertEqual(liturgical(2026, 12, 6).week, 2)
        XCTAssertEqual(liturgical(2026, 2, 22).week, 1)
        XCTAssertEqual(liturgical(2026, 3, 15).week, 4)
        XCTAssertEqual(liturgical(2026, 4, 5).week, 1)
        XCTAssertEqual(liturgical(2026, 4, 12).week, 2)
    }

    func testWeeksStayWithinTheirSeasonForSixYears() {
        var current = date(2025, 1, 1)
        let last = date(2030, 12, 31)
        while current <= last {
            let day = LiturgicalCalendar.day(for: current, calendar: calendar)
            if let week = day.week {
                XCTAssert((1...34).contains(week), "\(day)")
            }
            current = calendar.date(byAdding: .day, value: 1, to: current)!
        }
    }

    func testTheDayIsJudgedInTheTimeZoneOfTheCalendar() {
        // 23:30 on 24 December in São Paulo is already 25 December in UTC.
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let lateEve = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 23, minute: 30))!
        XCTAssertEqual(LiturgicalCalendar.day(for: lateEve, calendar: calendar).season, .advent)
        XCTAssertEqual(LiturgicalCalendar.day(for: lateEve, calendar: utc).season, .christmas)
    }
}
