import SwiftUI

/// Thematic index of the Catechism. Each theme opens the reader at its first paragraph.
struct ThemesView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale

    var body: some View {
        ScreenScroll(spacing: 26) {
            Text("Toque em um tema para abrir o primeiro parágrafo dele no Catecismo.")
                .font(.subheadline)
                .foregroundStyle(CatecismoTheme.muted)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(CatechismPart.allCases) { part in
                VStack(alignment: .leading, spacing: 12) {
                    if let title = library.guide(withID: part.guideID)?.title {
                        SectionHeading(title: LocalizedStringKey(title))
                    }
                    ForEach(CatechismThemes.all.filter { $0.part == part }) { theme in
                        NavigationLink(value: Route.paragraph(theme.firstParagraph)) {
                            ThemeRow(theme: theme, locale: locale)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("theme-\(theme.id)")
                    }
                }
            }
        }
        .navigationTitle(L10n.string("Temas do Catecismo", locale))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("screen-themes")
    }
}

/// One theme: its icon, title and the paragraph numbers it covers.
private struct ThemeRow: View {
    let theme: CatechismTheme
    let locale: Locale

    /// Read as, for example, "Batismo, parágrafos 1213 a 1284".
    private var spokenLabel: String {
        let paragraphs = theme.ranges.map { range in
            L10n.format("parágrafos %lld a %lld", locale, range.lowerBound, range.upperBound)
        }
        return ([L10n.string(theme.titleKey, locale)] + paragraphs).joined(separator: ", ")
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: theme.icon)
                .font(.title3)
                .foregroundStyle(CatecismoTheme.goldText)
                .frame(width: 44, height: 44)
                .background(CatecismoTheme.canvas, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(theme.titleKey))
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(CatecismoTheme.ink)
                    .multilineTextAlignment(.leading)
                Text(verbatim: "§§\(theme.rangeText)")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(CatecismoTheme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(CatecismoTheme.muted)
                .accessibilityHidden(true)
        }
        .card(padding: 14, radius: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }
}
