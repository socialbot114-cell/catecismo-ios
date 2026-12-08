import SwiftUI

struct MyLibraryView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    @State private var quotePendingRemoval: Quote?
    @State private var sharedPassage: SharedPassage?
    @State private var showsSettings = false

    private var favoriteGuides: [Guide] { library.guides.filter { library.isFavorite($0.id) } }

    var body: some View {
        ScreenScroll {
            SectionHeading(title: "Seu caminho", subtitle: "Salvo somente neste aparelho")
                .accessibilityIdentifier("my-library-heading")

            HStack(alignment: .top, spacing: 10) {
                StatCard(value: "\(library.streak())", label: "Dias seguidos", symbol: "flame.fill")
                StatCard(value: "\(library.startedGuideCount)", label: "Leituras iniciadas", symbol: "book.pages.fill")
                StatCard(value: "\(library.readingMinutes)", label: "Minutos lendo", symbol: "clock.fill")
            }
            .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 12) {
                SectionHeading(title: "Favoritos")
                    .accessibilityIdentifier("my-library-favorites-heading")
                if favoriteGuides.isEmpty {
                    EmptyStateCard(symbol: "heart", title: "Seus favoritos aparecerão aqui", message: "Toque no coração durante a leitura para guardá-la aqui.")
                } else {
                    GuideGrid(guides: favoriteGuides)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                SectionHeading(title: "Citações")
                    .accessibilityIdentifier("my-library-quotes-heading")
                if library.quotes.isEmpty {
                    EmptyStateCard(symbol: "bookmark", title: "Ainda não há citações", message: "No leitor, toque em ··· para salvar um trecho.")
                } else {
                    ForEach(library.quotes.reversed()) { quote in
                        quoteRow(quote)
                    }
                }
            }
        }
        .accessibilityIdentifier("screen-saved")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SettingsButton(isPresented: $showsSettings)
            }
        }
        .sheet(isPresented: $showsSettings) { SettingsView() }
        .sheet(item: $sharedPassage) { passage in
            QuoteShareView(passage: passage)
                .environment(\.locale, locale)
        }
        .confirmationDialog(
            L10n.string("Remover esta citação?", locale),
            isPresented: Binding(get: { quotePendingRemoval != nil }, set: { if !$0 { quotePendingRemoval = nil } }),
            titleVisibility: .visible,
            presenting: quotePendingRemoval
        ) { quote in
            Button("Remover citação", role: .destructive) { library.removeQuote(quote) }
            Button("Cancelar", role: .cancel) {}
        }
    }

    private func passage(for quote: Quote) -> SharedPassage {
        let guide = library.guide(withID: quote.guideID)
        if guide?.isCatechism == true, let number = CatechismText.number(of: quote.text) {
            return SharedPassage(text: CatechismText.displayText(of: quote.text), source: "\(L10n.string("Catecismo", locale)) §\(number)")
        }
        var parts = [guide?.title]
        if let guide, let position = library.position(of: quote, in: guide) {
            parts.append(guide.chapters[position.chapter].title)
        }
        return SharedPassage(text: quote.text, source: parts.compactMap { $0 }.joined(separator: " · "))
    }

    private func quoteRow(_ quote: Quote) -> some View {
        let passage = passage(for: quote)
        let guide = library.guide(withID: quote.guideID)
        return VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: passage.text)
                .font(.system(.body, design: .serif))
                .lineSpacing(5)
                .foregroundStyle(CatecismoTheme.ink)
                .lineLimit(8)
            HStack(spacing: 4) {
                if let guide {
                    NavigationLink(value: Route.guide(guide.id, library.position(of: quote, in: guide))) {
                        Label(passage.source, systemImage: "arrow.up.right")
                            .labelStyle(TrailingIconLabelStyle())
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(CatecismoTheme.goldText)
                            .multilineTextAlignment(.leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Abrir o trecho no leitor"))
                    .accessibilityIdentifier("quote-open-source")
                }
                Spacer(minLength: 8)
                Button { sharedPassage = passage } label: {
                    Image(systemName: "square.and.arrow.up")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("Compartilhar citação"))
                Button(role: .destructive) { quotePendingRemoval = quote } label: {
                    Image(systemName: "trash")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("Remover citação"))
            }
        }
        .card()
    }
}

private struct StatCard: View {
    let value: String
    let label: LocalizedStringKey
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(CatecismoTheme.goldText)
                .accessibilityHidden(true)
            Text(verbatim: value)
                .font(CatecismoTheme.display(26))
                .foregroundStyle(CatecismoTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label)
                .font(.caption)
                .foregroundStyle(CatecismoTheme.muted)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .card(padding: 14, radius: 20)
        .accessibilityElement(children: .combine)
    }
}
