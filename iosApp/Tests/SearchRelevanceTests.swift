import XCTest
@testable import Catecismo

/// Plural and singular tolerance, word-start matching, ranking, the paragraph-number jump, and recent searches.
final class SearchRelevanceTests: XCTestCase {
    private static let passages = [
        "Os sacramentos são sinais eficazes da graça.",
        "Cada sacramento confere uma graça.",
        "Ninguém deve cometer pecados graves.",
        "O pecado original foi perdoado.",
        "Os mandamentos da lei de Deus.",
        "A oração é elevação da alma.",
        "Reze as orações da manhã.",
        "Jesus é o pão da vida.",
        "Os pães foram multiplicados.",
        "As virtudes teologais são três.",
        "A virtude da justiça é cardeal.",
        "O ato humano é voluntário.",
        "Cada lei de Deus é justa."
    ]

    private var index: LibrarySearchIndex!

    override func setUp() {
        super.setUp()
        index = LibrarySearchIndex(guides: [makeGuide(chapters: [Chapter(title: "Capítulo", paragraphs: Self.passages)])])
    }

    private func makeGuide(id: String = "teste-busca", chapters: [Chapter]) -> Guide {
        Guide(
            id: id,
            title: "Guia de teste",
            author: "Autor",
            year: 2026,
            category: "Teste",
            description: "Descrição do guia",
            context: "Contexto",
            chapters: chapters,
            sourceURL: "https://example.org/guia"
        )
    }

    /// Paragraph positions of the hits for `query` in the test guide.
    private func paragraphs(for query: String) -> [Int] {
        index.search(query).hits.map(\.paragraphIndex)
    }

    func testPluralFindsSingularAndSingularFindsPlural() {
        XCTAssertEqual(Set(paragraphs(for: "sacramentos")), [0, 1])
        XCTAssertEqual(Set(paragraphs(for: "sacramento")), [0, 1])
        XCTAssertEqual(Set(paragraphs(for: "pecados")), [2, 3])
        XCTAssertEqual(Set(paragraphs(for: "pecado")), [2, 3])
        XCTAssertEqual(Set(paragraphs(for: "orações")), [5, 6])
        XCTAssertEqual(Set(paragraphs(for: "oração")), [5, 6])
        XCTAssertEqual(Set(paragraphs(for: "virtudes")), [9, 10])
        XCTAssertEqual(Set(paragraphs(for: "virtude")), [9, 10])
        XCTAssertEqual(Set(paragraphs(for: "mandamentos")), [4])
        XCTAssertEqual(Set(paragraphs(for: "mandamento")), [4])
        XCTAssertEqual(Set(paragraphs(for: "leis")), [4, 12])
        XCTAssertEqual(Set(paragraphs(for: "lei")), [4, 12])
        XCTAssertEqual(Set(paragraphs(for: "pães")), [7, 8])
        XCTAssertEqual(Set(paragraphs(for: "pão")), [7, 8])
    }

    func testStemRulesStayConservative() {
        XCTAssertEqual(SearchStem.stem("leis"), "lei")
        XCTAssertEqual(SearchStem.stem("mais"), "mai")
        XCTAssertEqual(SearchStem.stem("animais"), "animal")
        XCTAssertEqual(SearchStem.stem("papeis"), "papel")
        XCTAssertEqual(SearchStem.stem("homens"), "homem")
        XCTAssertEqual(SearchStem.stem("mulheres"), "mulher")
        XCTAssertEqual(SearchStem.stem("oracoes"), "oracao")
        XCTAssertEqual(SearchStem.stem("paes"), "pao")
        XCTAssertEqual(SearchStem.stem("pao"), "pao")
        XCTAssertEqual(SearchStem.stem("oracao"), "oracao")
    }

    func testShortWordsKeepSubstringMatchingWithoutReachingOtherWords() {
        // "ato" is a short word: it finds "ato" and no longer word that merely contains other letters.
        XCTAssertEqual(paragraphs(for: "ato"), [11])
        XCTAssertFalse(paragraphs(for: "ato").contains(3))
    }

    func testLongWordsMatchOnlyAtWordStarts() {
        XCTAssertTrue(paragraphs(for: "ustica").isEmpty, "inside \"justica\"")
        XCTAssertEqual(Set(paragraphs(for: "justiça")), [10])
    }

    func testExactPhraseRanksFirstThenExactWordsThenStems() {
        let ranking = LibrarySearchIndex(guides: [makeGuide(chapters: [Chapter(title: "Capítulo", paragraphs: [
            "Um pecado venial é leve. Outro mortal também.",
            "Os pecados mortais destroem a graça.",
            "Há pecado mortal grave."
        ])])])
        XCTAssertEqual(ranking.search("pecado mortal").hits.map(\.paragraphIndex), [2, 0, 1])
    }

    func testChapterTitleMatchBreaksTiesAndEqualRanksKeepReadingOrder() {
        let titled = LibrarySearchIndex(guides: [makeGuide(chapters: [
            Chapter(title: "Outros temas", paragraphs: ["Fala do batismo.", "Mais um sinal."]),
            Chapter(title: "O batismo", paragraphs: ["Fala do batismo também."])
        ])])
        XCTAssertEqual(titled.search("batismo").hits.map(\.chapterIndex), [1, 0])

        let ties = LibrarySearchIndex(guides: [makeGuide(chapters: [
            Chapter(title: "Capítulo", paragraphs: ["Um sinal eficaz.", "Outro sinal eficaz."])
        ])])
        XCTAssertEqual(ties.search("sinal").hits.map(\.paragraphIndex), [0, 1])
    }

    func testTruncationKeepsTheBestHits() {
        // Many stem-only matches come first in the text; the one exact match is last and must still rank first.
        var texts = (0..<(LibrarySearchIndex.maxHits + 9)).map { "Os pecados são graves, parágrafo \($0)." }
        texts.append("O pecado é grave.")
        let results = LibrarySearchIndex(guides: [makeGuide(chapters: [Chapter(title: "Capítulo", paragraphs: texts)])]).search("pecado")
        XCTAssertEqual(results.hits.count, LibrarySearchIndex.maxHits)
        XCTAssertTrue(results.truncated)
        XCTAssertEqual(results.hits.first?.paragraphIndex, texts.count - 1)
    }

    func testParagraphNumberStillJumpsToTheCatechism() throws {
        let catechism = Guide(
            id: "catecismo-parte-1",
            title: "Catecismo",
            author: "Igreja",
            year: 1992,
            category: "Catecismo",
            description: "Texto",
            context: "",
            chapters: [Chapter(title: "Capítulo", paragraphs: ["2216. Primeiro texto.", "2217. Texto sobre a graça."])],
            sourceURL: ""
        )
        let numbered = LibrarySearchIndex(guides: [catechism])
        for query in ["§2217", "§ 2217", "2217", "n. 2217"] {
            let hit = try XCTUnwrap(numbered.search(query).hits.first, query)
            XCTAssertEqual(hit.paragraphIndex, 1, query)
        }
        XCTAssertEqual(LibrarySearchIndex.requestedParagraphNumber(in: "§2217"), 2217)
        XCTAssertNil(LibrarySearchIndex.requestedParagraphNumber(in: "Parte III"))
        XCTAssertNil(LibrarySearchIndex.requestedParagraphNumber(in: "12345"))
    }

    func testHighlightAndSnippetFollowStemMatches() {
        let segments = LibrarySearchIndex.highlightSegments(of: "Os sacramento são", terms: LibrarySearchIndex.terms(in: "sacramentos"))
        XCTAssertEqual(segments.filter { $0.isMatch }.map { $0.text }, ["sacramento"])

        let text = String(repeating: "a ", count: 200) + "sacramentos" + String(repeating: " b", count: 200)
        let snippet = LibrarySearchIndex.snippet(of: text, matching: LibrarySearchIndex.terms(in: "sacramento"))
        XCTAssertTrue(snippet.contains("sacramentos"))
        XCTAssertTrue(snippet.hasPrefix("…") && snippet.hasSuffix("…"))
    }
}

final class RecentSearchesTests: XCTestCase {
    func testInsertPutsTheNewestFirst() {
        var searches = RecentSearches.insert("Batismo", into: [])
        searches = RecentSearches.insert("oração", into: searches)
        XCTAssertEqual(searches, ["oração", "Batismo"])
    }

    func testInsertReplacesRepeatedSearchesWhateverTheCaseOrAccents() {
        let searches = RecentSearches.insert("ORAÇÃO", into: ["Batismo", "oração", "Pai Nosso"])
        XCTAssertEqual(searches, ["ORAÇÃO", "Batismo", "Pai Nosso"])
        XCTAssertEqual(RecentSearches.insert("pai   nosso", into: searches), ["pai   nosso", "ORAÇÃO", "Batismo"])
    }

    func testInsertTrimsAndIgnoresBlankSearches() {
        XCTAssertEqual(RecentSearches.insert("  Pai Nosso  ", into: []), ["Pai Nosso"])
        XCTAssertEqual(RecentSearches.insert(" \n ", into: ["Pai Nosso"]), ["Pai Nosso"])
    }

    func testInsertKeepsOnlyTheLatestSearches() {
        var searches: [String] = []
        for number in 1...(RecentSearches.limit + 4) {
            searches = RecentSearches.insert("busca \(number)", into: searches)
        }
        XCTAssertEqual(searches.count, RecentSearches.limit)
        XCTAssertEqual(searches.first, "busca \(RecentSearches.limit + 4)")
        XCTAssertEqual(searches.last, "busca 5")
    }

    func testDecodeIgnoresGarbage() {
        XCTAssertEqual(RecentSearches.decode(""), [])
        XCTAssertEqual(RecentSearches.decode("não é json"), [])
        XCTAssertEqual(RecentSearches.decode("{\"busca\": 1}"), [])
        XCTAssertEqual(RecentSearches.decode("[1, 2, 3]"), [])
        XCTAssertEqual(RecentSearches.decode("[\"a\", 7]"), [])
    }

    func testDecodeDropsBlankAndRepeatedEntries() {
        XCTAssertEqual(RecentSearches.decode("[\"a\", \"A\", \"  \", \"b\"]"), ["a", "b"])
    }

    func testEncodeRoundTripsAndDecodeKeepsTheLimit() {
        let searches = ["oração", "Pai Nosso", "§ 2217"]
        XCTAssertEqual(RecentSearches.decode(RecentSearches.encode(searches)), searches)
        let many = (1...(RecentSearches.limit + 3)).map { "busca \($0)" }
        XCTAssertEqual(RecentSearches.decode(RecentSearches.encode(many)).count, RecentSearches.limit)
    }
}
