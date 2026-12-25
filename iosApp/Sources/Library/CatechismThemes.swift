import Foundation

/// The four parts of the Catechism, which group the thematic index.
enum CatechismPart: Int, CaseIterable, Identifiable {
    case profession = 1, celebration, life, prayer

    var id: Int { rawValue }
    /// The bundled part whose translated title heads its group.
    var guideID: String { "catecismo-parte-\(rawValue)" }
}

/// A subject of the Catechism and the paragraphs that treat it.
struct CatechismTheme: Identifiable {
    let id: String
    /// Portuguese title, also used as the localization key.
    let titleKey: String
    /// SF Symbol name.
    let icon: String
    let part: CatechismPart
    /// Inclusive paragraph ranges in reading order.
    let ranges: [ClosedRange<Int>]

    /// The paragraph the theme opens at in the reader.
    var firstParagraph: Int { ranges.first?.lowerBound ?? CatechismText.validNumbers.lowerBound }

    /// "1213–1284", or "484–511, 963–975" for a theme with several ranges.
    var rangeText: String {
        ranges.map { "\($0.lowerBound)–\($0.upperBound)" }.joined(separator: ", ")
    }
}

/// Thematic index of the Catechism. The ranges follow the Catechism's own section headings.
/// CatechismThemesTests checks that every boundary resolves inside its part of the bundled text.
enum CatechismThemes {
    static let all: [CatechismTheme] = [
        // Part I: the profession of faith
        CatechismTheme(id: "revelacao", titleKey: "Revelação de Deus", icon: "book.pages", part: .profession, ranges: [50...141]),
        CatechismTheme(id: "fe", titleKey: "A fé", icon: "hand.raised.fill", part: .profession, ranges: [142...184]),
        CatechismTheme(id: "credo", titleKey: "O Credo", icon: "text.quote", part: .profession, ranges: [185...1065]),
        CatechismTheme(id: "trindade", titleKey: "A Santíssima Trindade", icon: "triangle.fill", part: .profession, ranges: [232...267]),
        CatechismTheme(id: "criacao", titleKey: "A criação", icon: "leaf.fill", part: .profession, ranges: [279...421]),
        CatechismTheme(id: "jesus-cristo", titleKey: "Jesus Cristo", icon: "cross.fill", part: .profession, ranges: [422...682]),
        CatechismTheme(id: "virgem-maria", titleKey: "A Virgem Maria", icon: "star.circle.fill", part: .profession, ranges: [484...511, 963...975]),
        CatechismTheme(id: "espirito-santo", titleKey: "O Espírito Santo", icon: "wind", part: .profession, ranges: [683...747]),
        CatechismTheme(id: "igreja", titleKey: "A Igreja", icon: "building.columns.fill", part: .profession, ranges: [748...975]),
        CatechismTheme(id: "vida-eterna", titleKey: "A vida eterna", icon: "infinity", part: .profession, ranges: [1020...1060]),

        // Part II: the celebration of the Christian mystery
        CatechismTheme(id: "liturgia", titleKey: "A liturgia", icon: "music.note.list", part: .celebration, ranges: [1066...1209]),
        CatechismTheme(id: "sacramentos", titleKey: "Os sacramentos", icon: "seal.fill", part: .celebration, ranges: [1210...1666]),
        CatechismTheme(id: "batismo", titleKey: "Batismo", icon: "drop.fill", part: .celebration, ranges: [1213...1284]),
        CatechismTheme(id: "confirmacao", titleKey: "Confirmação", icon: "flame.fill", part: .celebration, ranges: [1285...1321]),
        CatechismTheme(id: "eucaristia", titleKey: "Eucaristia", icon: "wineglass", part: .celebration, ranges: [1322...1419]),
        CatechismTheme(id: "penitencia", titleKey: "Penitência e reconciliação", icon: "arrow.uturn.backward.circle", part: .celebration, ranges: [1422...1498]),
        CatechismTheme(id: "uncao-dos-enfermos", titleKey: "Unção dos enfermos", icon: "cross.vial.fill", part: .celebration, ranges: [1499...1532]),
        CatechismTheme(id: "ordem", titleKey: "Ordem", icon: "key.fill", part: .celebration, ranges: [1536...1600]),
        CatechismTheme(id: "matrimonio", titleKey: "Matrimônio", icon: "heart.circle.fill", part: .celebration, ranges: [1601...1666]),

        // Part III: life in Christ
        CatechismTheme(id: "dignidade", titleKey: "A dignidade da pessoa humana", icon: "person.fill", part: .life, ranges: [1700...1876]),
        CatechismTheme(id: "lei-moral", titleKey: "A lei moral e a graça", icon: "scale.3d", part: .life, ranges: [1949...2051]),
        CatechismTheme(id: "dez-mandamentos", titleKey: "Os Dez Mandamentos", icon: "10.circle.fill", part: .life, ranges: [2052...2557]),

        // Part IV: Christian prayer
        CatechismTheme(id: "oracao", titleKey: "A oração cristã", icon: "hands.and.sparkles", part: .prayer, ranges: [2558...2758]),
        CatechismTheme(id: "pai-nosso", titleKey: "O Pai-Nosso", icon: "quote.bubble.fill", part: .prayer, ranges: [2759...2865]),
    ]
}
