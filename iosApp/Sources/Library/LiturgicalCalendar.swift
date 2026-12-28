import Foundation

/// Colour of a liturgical day. The UI turns it into a small tint; it is never the only cue.
enum LiturgicalColor: String, Equatable {
    case violet, white, green, red, rose
}

/// Seasons of the general calendar of the Roman Rite (ordinary form).
enum LiturgicalSeason: String, Equatable {
    case advent, christmas, ordinaryTime, lent, paschalTriduum, easter

    /// Portuguese name, which is also the localization key.
    var titleKey: String {
        switch self {
        case .advent: return "Advento"
        case .christmas: return "Tempo do Natal"
        case .ordinaryTime: return "Tempo Comum"
        case .lent: return "Quaresma"
        case .paschalTriduum: return "Tríduo Pascal"
        case .easter: return "Tempo Pascal"
        }
    }

    /// Localization key of the week label, with the week number as `%lld`. Nil for seasons counted without weeks.
    var weekKey: String? {
        switch self {
        case .advent: return "%lldª semana do Advento"
        case .ordinaryTime: return "%lldª semana do Tempo Comum"
        case .lent: return "%lldª semana da Quaresma"
        case .easter: return "%lldª semana da Páscoa"
        case .christmas, .paschalTriduum: return nil
        }
    }

    /// Colour of the season itself. Some named days override it in `LiturgicalCalendar.day`.
    var color: LiturgicalColor {
        switch self {
        case .advent, .lent: return .violet
        case .christmas, .easter: return .white
        case .ordinaryTime: return .green
        case .paschalTriduum: return .red
        }
    }
}

/// What the general calendar says about one day.
struct LiturgicalDay: Equatable {
    let season: LiturgicalSeason
    let color: LiturgicalColor
    /// Week of the season, where the season is counted in weeks. Weeks start on Sunday.
    let week: Int?
    /// Localization key of a named day, such as "Domingo de Ramos". Nil on ordinary days.
    let specialKey: String?
}

/// General calendar of the Roman Rite (ordinary form), computed on the device. Nothing is downloaded.
///
/// Only the universal rules are applied:
/// - Epiphany is on 6 January. Brazil moves it to a Sunday between 2 and 8 January; that transfer is not applied.
/// - Baptism of the Lord is the first Sunday strictly after 6 January. Where the Sunday is 7 or 8 January, some
///   national calendars put the feast on the following Monday; that variant is not applied either.
/// - First Sunday of Advent is the Sunday between 27 November and 3 December.
/// - Lent runs from Ash Wednesday (Easter − 46) to the Wednesday of Holy Week; the Triduum is Easter − 3 to Easter − 1.
/// - Easter time runs to Pentecost (Easter + 49).
enum LiturgicalCalendar {
    /// Easter Sunday of a Gregorian year (Anonymous Gregorian algorithm, Meeus/Jones/Butcher).
    static func easter(year: Int) -> DateComponents {
        let (month, day) = easterMonthDay(year: year)
        return DateComponents(year: year, month: month, day: day)
    }

    /// The liturgical day of `date`, judged by the calendar day in the time zone of `calendar`.
    static func day(for date: Date, calendar: Calendar) -> LiturgicalDay {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 2000
        let today = serial(year: year, month: parts.month ?? 1, day: parts.day ?? 1)
        return classify(today, year: year)
    }

    private static func classify(_ today: Int, year: Int) -> LiturgicalDay {
        let easterDay = easterSerial(year: year)
        let advent = sundayOnOrAfter(serial(year: year, month: 11, day: 27))
        let christmas = serial(year: year, month: 12, day: 25)
        let epiphany = serial(year: year, month: 1, day: 6)
        let baptism = sundayOnOrAfter(serial(year: year, month: 1, day: 7))

        if today >= advent && today < christmas {
            // Gaudete Sunday, the third Sunday of Advent, is rose.
            let color: LiturgicalColor = today == advent + 14 ? .rose : .violet
            return LiturgicalDay(season: .advent, color: color, week: (today - advent) / 7 + 1, specialKey: nil)
        }

        if today >= christmas || today <= baptism {
            let specialKey: String?
            switch today {
            case christmas: specialKey = "Natal do Senhor"
            case epiphany: specialKey = "Epifania do Senhor"
            case baptism: specialKey = "Batismo do Senhor"
            // January 1, five days before the Epiphany.
            case epiphany - 5: specialKey = "Santa Maria, Mãe de Deus"
            default: specialKey = today > christmas && today <= christmas + 6 ? "Oitava do Natal" : nil
            }
            return LiturgicalDay(season: .christmas, color: .white, week: nil, specialKey: specialKey)
        }

        if today < easterDay - 46 {
            // First part of Ordinary Time: week 1 begins on the Monday after the Baptism of the Lord.
            return LiturgicalDay(season: .ordinaryTime, color: .green, week: (today - baptism) / 7 + 1, specialKey: nil)
        }

        if today <= easterDay - 4 {
            return lent(today, easter: easterDay)
        }

        if today <= easterDay - 1 {
            // Colours of each day's main celebration: white for the Lord's Supper, red for the Passion,
            // and violet for Holy Saturday, which has no Mass before the Vigil.
            let specialKey: String
            let color: LiturgicalColor
            switch today - easterDay {
            case -3: specialKey = "Quinta-feira Santa"; color = .white
            case -2: specialKey = "Sexta-feira Santa"; color = .red
            default: specialKey = "Sábado Santo"; color = .violet
            }
            return LiturgicalDay(season: .paschalTriduum, color: color, week: nil, specialKey: specialKey)
        }

        if today <= easterDay + 49 {
            let color: LiturgicalColor = today == easterDay + 49 ? .red : .white
            let specialKey: String?
            if today == easterDay {
                specialKey = "Domingo de Páscoa"
            } else if today == easterDay + 49 {
                specialKey = "Pentecostes"
            } else {
                specialKey = nil
            }
            return LiturgicalDay(season: .easter, color: color, week: (today - easterDay) / 7 + 1, specialKey: specialKey)
        }

        // Second part of Ordinary Time: counted back from the 34th week, which ends on the Saturday before Advent.
        return LiturgicalDay(season: .ordinaryTime, color: .green, week: 34 - (advent - 1 - today) / 7, specialKey: nil)
    }

    private static func lent(_ today: Int, easter easterDay: Int) -> LiturgicalDay {
        let firstSunday = easterDay - 42
        if today == easterDay - 46 {
            return LiturgicalDay(season: .lent, color: .violet, week: nil, specialKey: "Quarta-feira de Cinzas")
        }
        if today < firstSunday {
            // Thursday to Saturday after Ash Wednesday belong to no numbered week yet.
            return LiturgicalDay(season: .lent, color: .violet, week: nil, specialKey: "Depois das Cinzas")
        }
        if today < easterDay - 7 {
            // Laetare Sunday, the fourth Sunday of Lent, is rose.
            let color: LiturgicalColor = today == easterDay - 21 ? .rose : .violet
            return LiturgicalDay(season: .lent, color: color, week: (today - firstSunday) / 7 + 1, specialKey: nil)
        }
        if today == easterDay - 7 {
            return LiturgicalDay(season: .lent, color: .red, week: nil, specialKey: "Domingo de Ramos")
        }
        return LiturgicalDay(season: .lent, color: .violet, week: nil, specialKey: "Semana Santa")
    }

    /// Days since 1 January 1970 in the proleptic Gregorian calendar (Howard Hinnant's algorithm).
    /// Whole days as integers keep the arithmetic exact whatever the time zone or daylight saving time.
    private static func serial(year: Int, month: Int, day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let monthFromMarch = (month + 9) % 12
        let dayOfYear = (153 * monthFromMarch + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    /// 0 is Sunday and 6 is Saturday. 1 January 1970 was a Thursday.
    private static func weekday(_ days: Int) -> Int {
        ((days + 4) % 7 + 7) % 7
    }

    private static func sundayOnOrAfter(_ days: Int) -> Int {
        days + (7 - weekday(days)) % 7
    }

    private static func easterSerial(year: Int) -> Int {
        let (month, day) = easterMonthDay(year: year)
        return serial(year: year, month: month, day: day)
    }

    private static func easterMonthDay(year: Int) -> (month: Int, day: Int) {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = (h + l - 7 * m + 114) % 31 + 1
        return (month, day)
    }
}
