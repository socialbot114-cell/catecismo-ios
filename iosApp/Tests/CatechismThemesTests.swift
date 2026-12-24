import XCTest
@testable import Catecismo

final class CatechismThemesTests: XCTestCase {
    private let repository = BundleGuideRepository()

    func testRangesAreOrderedAndInsideTheCatechism() {
        for theme in CatechismThemes.all {
            XCTAssertFalse(theme.ranges.isEmpty, theme.id)
            for range in theme.ranges {
                XCTAssertLessThanOrEqual(range.lowerBound, range.upperBound, theme.id)
                XCTAssertTrue(CatechismText.validNumbers.contains(range.lowerBound), theme.id)
                XCTAssertTrue(CatechismText.validNumbers.contains(range.upperBound), theme.id)
            }
        }
    }

    func testIdsAreUniqueAndEveryThemeHasATitleAndIcon() {
        let themes = CatechismThemes.all
        XCTAssertEqual(Set(themes.map(\.id)).count, themes.count)
        XCTAssertTrue(themes.allSatisfy { !$0.titleKey.isEmpty && !$0.icon.isEmpty })
    }

    /// Every boundary must resolve to a paragraph of the part the theme is listed under.
    func testEveryBoundaryOpensInsideItsPart() throws {
        let index = LibrarySearchIndex(guides: try repository.loadGuides())
        for theme in CatechismThemes.all {
            for range in theme.ranges {
                for number in [range.lowerBound, range.upperBound] {
                    let location = try XCTUnwrap(index.location(ofParagraph: number), "\(theme.id) §\(number)")
                    XCTAssertEqual(location.guideID, theme.part.guideID, "\(theme.id) §\(number)")
                }
            }
        }
    }

    func testThemeTitlesAreTranslated() {
        for theme in CatechismThemes.all {
            for language in ["en", "es", "fr"] {
                XCTAssertNotEqual(L10n.string(theme.titleKey, Locale(identifier: language)), theme.titleKey, "\(theme.id) \(language)")
            }
        }
    }
}
