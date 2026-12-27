import XCTest
@testable import Catecismo

final class DeepLinkTests: XCTestCase {
    private let date: Date = {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 26
        components.hour = 12
        return Calendar.current.date(from: components)!
    }()

    private func route(_ link: String, today: Date? = nil) -> Route? {
        guard let url = URL(string: link) else {
            XCTFail("Not a URL: \(link)")
            return nil
        }
        return DeepLink.route(from: url, today: today ?? date)
    }

    func testParagraphLinksOpenTheNumberedParagraph() {
        XCTAssertEqual(route("catecismo://paragrafo/1"), Route.paragraph(1))
        XCTAssertEqual(route("catecismo://paragrafo/27"), Route.paragraph(27))
        XCTAssertEqual(route("catecismo://paragrafo/2865"), Route.paragraph(2865))
    }

    func testParagraphNumbersOutsideTheCatechismAreRejected() {
        XCTAssertNil(route("catecismo://paragrafo/0"))
        XCTAssertNil(route("catecismo://paragrafo/2866"))
        XCTAssertNil(route("catecismo://paragrafo/-1"))
        XCTAssertNil(route("catecismo://paragrafo/abc"))
        XCTAssertNil(route("catecismo://paragrafo/+27"))
        XCTAssertNil(route("catecismo://paragrafo/2.7"))
        XCTAssertNil(route("catecismo://paragrafo/99999999999999999999"))
        XCTAssertNil(route("catecismo://paragrafo"))
        XCTAssertNil(route("catecismo://paragrafo/27/1"))
    }

    func testGuideLinksOpenTheGuideOrOneOfItsChapters() {
        XCTAssertEqual(route("catecismo://guia/o-dom-da-fe"), Route.guide("o-dom-da-fe", nil))
        XCTAssertEqual(
            route("catecismo://guia/o-dom-da-fe/1"),
            Route.guide("o-dom-da-fe", ReadingPosition(chapter: 0, paragraph: 0))
        )
        XCTAssertEqual(
            route("catecismo://guia/catecismo-parte-2/4"),
            Route.guide("catecismo-parte-2", ReadingPosition(chapter: 3, paragraph: 0))
        )
    }

    func testGuideLinksRejectUnknownGuidesAndBadChapters() {
        XCTAssertNil(route("catecismo://guia"))
        XCTAssertNil(route("catecismo://guia/nao-existe"))
        XCTAssertNil(route("catecismo://guia/o-dom-da-fe/0"))
        XCTAssertNil(route("catecismo://guia/o-dom-da-fe/-2"))
        XCTAssertNil(route("catecismo://guia/o-dom-da-fe/primeiro"))
        XCTAssertNil(route("catecismo://guia/o-dom-da-fe/1/2"))
    }

    func testPrayerLinksOpenTheNamedPrayer() {
        XCTAssertEqual(route("catecismo://oracao/our-father"), Route.prayer("our-father"))
        XCTAssertEqual(route("catecismo://oracao/hail-holy-queen"), Route.prayer("hail-holy-queen"))
        XCTAssertNil(route("catecismo://oracao"))
        XCTAssertNil(route("catecismo://oracao/OurFather"))
        XCTAssertNil(route("catecismo://oracao/our/father"))
    }

    func testRosaryAndTodayLinks() {
        XCTAssertEqual(route("catecismo://terco"), Route.rosary)
        XCTAssertNil(route("catecismo://terco/1"))
        XCTAssertEqual(route("catecismo://hoje"), Route.paragraph(Daily.paragraphNumber(on: date)))
        XCTAssertNil(route("catecismo://hoje/1"))
    }

    func testEnglishAliasesOpenTheSameRoutes() {
        XCTAssertEqual(route("catecismo://paragraph/27"), Route.paragraph(27))
        XCTAssertEqual(
            route("catecismo://guide/o-dom-da-fe/2"),
            Route.guide("o-dom-da-fe", ReadingPosition(chapter: 1, paragraph: 0))
        )
        XCTAssertEqual(route("catecismo://prayer/our-father"), Route.prayer("our-father"))
        XCTAssertEqual(route("catecismo://rosary"), Route.rosary)
        XCTAssertEqual(route("catecismo://today"), Route.paragraph(Daily.paragraphNumber(on: date)))
    }

    func testSchemeAndHostIgnoreCase() {
        XCTAssertEqual(route("CATECISMO://PARAGRAFO/27"), Route.paragraph(27))
    }

    func testOtherSchemesAndHostsAreRejected() {
        XCTAssertNil(route("catecismo://"))
        XCTAssertNil(route("catecismo://inicio"))
        XCTAssertNil(route("catecismo:paragrafo/27"))
        XCTAssertNil(route("https://paragrafo/27"))
    }

    func testEveryRouteRoundTripsThroughItsLink() {
        let routes: [Route] = [
            .paragraph(1),
            .paragraph(2865),
            .guide("o-dom-da-fe", nil),
            .guide("catecismo-parte-3", ReadingPosition(chapter: 0, paragraph: 0)),
            .prayer("hail-mary"),
            .rosary,
        ]
        for original in routes {
            let url = DeepLink.url(for: original)
            XCTAssertNotNil(url, "\(original)")
            XCTAssertEqual(url.flatMap { DeepLink.route(from: $0) }, original, "\(original)")
        }
    }

    func testLinksAreWrittenInTheDocumentedForm() {
        XCTAssertEqual(DeepLink.url(for: .paragraph(27))?.absoluteString, "catecismo://paragrafo/27")
        XCTAssertEqual(
            DeepLink.url(for: .guide("o-dom-da-fe", ReadingPosition(chapter: 2, paragraph: 0)))?.absoluteString,
            "catecismo://guia/o-dom-da-fe/3"
        )
        XCTAssertEqual(DeepLink.url(for: .prayer("our-father"))?.absoluteString, "catecismo://oracao/our-father")
        XCTAssertEqual(DeepLink.url(for: .rosary)?.absoluteString, "catecismo://terco")
    }

    func testRoutesWithoutAValidLinkHaveNoURL() {
        XCTAssertNil(DeepLink.url(for: .paragraph(0)))
        XCTAssertNil(DeepLink.url(for: .paragraph(2866)))
        XCTAssertNil(DeepLink.url(for: .guide("nao-existe", nil)))
        XCTAssertNil(DeepLink.url(for: .guide("o-dom-da-fe", ReadingPosition(chapter: -1, paragraph: 0))))
        XCTAssertNil(DeepLink.url(for: .prayer("Our Father")))
    }
}
