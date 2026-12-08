import Foundation

/// The traditional order of the Rosary, one step per prayer so beads can be counted on screen.
struct RosaryStep: Hashable {
    let prayerID: String
    /// 0...4 inside a decade; nil for the opening and closing prayers.
    var decade: Int? = nil
    /// 1...10 for the Hail Marys of a decade (1...3 in the opening).
    var bead: Int? = nil
    var beadCount: Int? = nil
    /// True for the step that announces the mystery of the decade.
    var announcesMystery = false
}

enum Rosary {
    static let decades = 5

    static func steps() -> [RosaryStep] {
        var steps = [
            RosaryStep(prayerID: "sign-of-cross"),
            RosaryStep(prayerID: "apostles-creed"),
            RosaryStep(prayerID: "our-father"),
        ]
        steps += (1...3).map { RosaryStep(prayerID: "hail-mary", bead: $0, beadCount: 3) }
        steps.append(RosaryStep(prayerID: "glory-be"))
        for decade in 0..<decades {
            steps.append(RosaryStep(prayerID: "our-father", decade: decade, announcesMystery: true))
            steps += (1...10).map { RosaryStep(prayerID: "hail-mary", decade: decade, bead: $0, beadCount: 10) }
            steps.append(RosaryStep(prayerID: "glory-be", decade: decade))
            steps.append(RosaryStep(prayerID: "fatima", decade: decade))
        }
        steps.append(RosaryStep(prayerID: "hail-holy-queen"))
        steps.append(RosaryStep(prayerID: "sign-of-cross"))
        return steps
    }

    /// Mysteries traditionally prayed on each weekday.
    static func mysterySetID(on date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.weekday, from: date) {
        case 2, 7: return "joyful"      // Monday, Saturday
        case 3, 6: return "sorrowful"   // Tuesday, Friday
        case 5: return "luminous"       // Thursday
        default: return "glorious"      // Sunday, Wednesday
        }
    }
}

/// Content for the "today" card: stable during a day, different the next one.
enum Daily {
    /// Self-contained paragraphs that read well on their own.
    static let paragraphs = [
        1, 27, 30, 50, 68, 142, 150, 166, 218, 221, 257, 260, 301, 356, 357, 458, 459, 460, 478, 516,
        520, 521, 542, 618, 654, 655, 689, 736, 782, 826, 836, 946, 957, 1010, 1023, 1024, 1068, 1074,
        1123, 1213, 1324, 1391, 1397, 1468, 1604, 1718, 1721, 1731, 1776, 1803, 1812, 1817, 1818, 1822,
        1827, 1829, 1832, 1878, 1889, 1972, 1996, 2013, 2055, 2067, 2096, 2097, 2158, 2172, 2203, 2302,
        2304, 2339, 2346, 2447, 2464, 2517, 2519, 2548, 2558, 2559, 2560, 2561, 2565, 2623, 2659, 2660,
        2742, 2744, 2761, 2763, 2777, 2828, 2844,
    ]

    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        calendar.ordinality(of: .day, in: .era, for: date) ?? 0
    }

    static func paragraphNumber(on date: Date, calendar: Calendar = .current) -> Int {
        paragraphs[dayNumber(date, calendar: calendar) % paragraphs.count]
    }

    /// A guide chapter that has reflection questions, rotating through every guide.
    static func reflection(on date: Date, guides: [Guide], calendar: Calendar = .current) -> (guide: Guide, chapter: Int, question: String)? {
        let candidates = guides.filter { !$0.isCatechism && $0.chapters.contains { $0.reflectionQuestions?.isEmpty == false } }
        guard !candidates.isEmpty else { return nil }
        let day = dayNumber(date, calendar: calendar)
        let guide = candidates[day % candidates.count]
        let chapter = (day / candidates.count) % guide.chapterCount
        guard let questions = guide.chapters[chapter].reflectionQuestions, !questions.isEmpty else { return nil }
        return (guide, chapter, questions[day % questions.count])
    }
}
