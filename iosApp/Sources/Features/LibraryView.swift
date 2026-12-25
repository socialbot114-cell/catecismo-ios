import SwiftUI

struct LibraryView: View {
    private enum Filter: Hashable {
        case all, catechism
        case category(String)
    }

    @EnvironmentObject private var library: LibraryViewModel
    @State private var query = ""
    @State private var results = LibrarySearchResults()
    @State private var searchedQuery = ""
    @State private var filter = Filter.all
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var matchedGuides: [Guide] { results.guideIDs.compactMap(library.guide(withID:)) }
    private var isSearchPending: Bool { !trimmedQuery.isEmpty && searchedQuery != trimmedQuery }
    private var categories: [String] { library.guides.filter { !$0.isCatechism }.map(\.category).uniqued() }
    /// The thematic index belongs with the Catechism parts, so it shows under "Tudo" and "Catecismo".
    private var showsThemesEntry: Bool {
        (filter == .all || filter == .catechism) && library.guides.contains(where: \.isCatechism)
    }

    private var filteredGuides: [Guide] {
        switch filter {
        case .all: return library.guides
        case .catechism: return library.guides.filter(\.isCatechism)
        case .category(let name): return library.guides.filter { !$0.isCatechism && $0.category == name }
        }
    }

    private var matchedPrayers: [Prayer] {
        let terms = LibrarySearchIndex.terms(in: trimmedQuery)
        guard !terms.isEmpty else { return [] }
        return library.prayerBook.prayers.filter { prayer in
            let text = LibrarySearchIndex.fold("\(prayer.title) \(prayer.paragraphs.joined(separator: " "))")
            return terms.allSatisfy { text.contains($0) }
        }
    }

    var body: some View {
        ScreenScroll(spacing: 18) {
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Encontre sua próxima leitura")
                        .font(CatecismoTheme.display(28))
                        .foregroundStyle(CatecismoTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Busque por palavra, tema ou número do parágrafo (ex.: §1691).")
                        .font(.subheadline)
                        .foregroundStyle(CatecismoTheme.muted)
                }
                Spacer(minLength: 0)
                ComponentArtwork(name: "component-library")
                    .frame(width: 104, height: 96)
                    .accessibilityHidden(true)
            }

            searchField

            if trimmedQuery.isEmpty {
                filterChips
                if showsThemesEntry {
                    themesEntry
                }
                GuideGrid(guides: filteredGuides)
            } else if isSearchPending && results.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else if results.isEmpty && matchedPrayers.isEmpty {
                ContentUnavailableView {
                    Label("Nenhum resultado", systemImage: "magnifyingglass")
                } description: {
                    Text("Tente buscar por outro título ou tema.")
                }
                .frame(maxWidth: .infinity, minHeight: 240)
            } else {
                searchResults
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .accessibilityIdentifier("screen-library")
        .task(id: "\(library.contentVersion)|\(trimmedQuery)") {
            await runSearch(trimmedQuery)
        }
        .onChange(of: library.contentVersion) { filter = .all }
    }

    private var themesEntry: some View {
        NavigationLink {
            ThemesView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "list.bullet.rectangle")
                    .font(.title2)
                    .foregroundStyle(CatecismoTheme.goldText)
                    .frame(width: 52, height: 52)
                    .background(CatecismoTheme.canvas, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Temas do Catecismo")
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(CatecismoTheme.ink)
                        .multilineTextAlignment(.leading)
                    Text("Sacramentos, mandamentos, oração e mais")
                        .font(.footnote)
                        .foregroundStyle(CatecismoTheme.muted)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(CatecismoTheme.muted)
                    .accessibilityHidden(true)
            }
            .card(padding: 14, radius: 22)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("library-themes")
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(CatecismoTheme.accent)
                .accessibilityHidden(true)
            TextField("Buscar palavra, tema ou parágrafo", text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { searchFocused = false }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityIdentifier("library-search-field")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(CatecismoTheme.muted)
                        .frame(width: 32, height: 44)
                }
                .accessibilityLabel("Limpar busca")
                .accessibilityIdentifier("library-clear-search")
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .background(CatecismoTheme.paper, in: Capsule())
        .overlay(Capsule().stroke(CatecismoTheme.hairline, lineWidth: 1))
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(Text("Tudo"), .all, identifier: "filter-all")
                chip(Text("Catecismo"), .catechism, identifier: "filter-catechism")
                ForEach(categories, id: \.self) { category in
                    chip(Text(LocalizedStringKey(category)), .category(category), identifier: "filter-\(category)")
                }
            }
        }
    }

    private func chip(_ label: Text, _ value: Filter, identifier: String) -> some View {
        let isSelected = filter == value
        return Button { filter = value } label: {
            label
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 15)
                .frame(minHeight: 38)
                .background(isSelected ? CatecismoTheme.accent : CatecismoTheme.paper, in: Capsule())
                .foregroundStyle(isSelected ? CatecismoTheme.onAccent : CatecismoTheme.ink)
                .overlay(Capsule().stroke(CatecismoTheme.hairline, lineWidth: isSelected ? 0 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private var searchResults: some View {
        if !matchedPrayers.isEmpty {
            SectionHeading(title: "Orações")
            ForEach(matchedPrayers) { prayer in
                NavigationLink(value: Route.prayer(prayer.id)) {
                    PrayerRow(prayer: prayer)
                }
                .buttonStyle(.plain)
            }
        }
        // When a paragraph number was asked for, that paragraph comes first, without guide cards above it.
        let askedForNumber = LibrarySearchIndex.requestedParagraphNumber(in: searchedQuery) != nil && !results.hits.isEmpty
        if !matchedGuides.isEmpty && !askedForNumber {
            GuideGrid(guides: matchedGuides)
        }
        if !results.hits.isEmpty {
            SectionHeading(title: "Trechos encontrados", subtitle: "Toque para abrir o parágrafo")
            LazyVStack(spacing: 10) {
                ForEach(results.hits) { hit in
                    if let guide = library.guide(withID: hit.guideID) {
                        NavigationLink(value: Route.guide(hit.guideID, ReadingPosition(chapter: hit.chapterIndex, paragraph: hit.paragraphIndex))) {
                            SearchHitRow(guide: guide, hit: hit, terms: LibrarySearchIndex.terms(in: searchedQuery))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("search-hit")
                    }
                }
            }
            if results.truncated {
                Text("Mostrando os primeiros \(LibrarySearchIndex.maxHits) trechos. Refine a busca para ver outros.")
                    .font(.footnote)
                    .foregroundStyle(CatecismoTheme.muted)
            }
        }
    }

    /// Debounced and run off the main thread: the Catechism alone has almost 3,000 paragraphs.
    private func runSearch(_ term: String) async {
        guard !term.isEmpty else {
            results = LibrarySearchResults()
            searchedQuery = ""
            return
        }
        try? await Task.sleep(nanoseconds: 220_000_000)
        guard !Task.isCancelled else { return }
        let index = library.searchIndex
        let found = await Task.detached(priority: .userInitiated) { index.search(term) }.value
        guard !Task.isCancelled else { return }
        results = found
        searchedQuery = term
    }
}

private struct SearchHitRow: View {
    let guide: Guide
    let hit: SearchHit
    let terms: [String]

    private var highlightedSnippet: AttributedString {
        var text = AttributedString(hit.snippet)
        for term in terms where term.count > 1 {
            var searchStart = text.startIndex
            while searchStart < text.endIndex,
                  let range = text[searchStart...].range(of: term, options: [.caseInsensitive, .diacriticInsensitive]) {
                text[range].backgroundColor = CatecismoTheme.highlight
                text[range].inlinePresentationIntent = .stronglyEmphasized
                searchStart = range.upperBound
            }
        }
        return text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(text: Text(verbatim: guide.title))
                .lineLimit(1)
            Text(verbatim: hit.chapterTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CatecismoTheme.accent)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(highlightedSnippet)
                .font(.system(.callout, design: .serif))
                .foregroundStyle(CatecismoTheme.ink)
                .lineLimit(4)
                .multilineTextAlignment(.leading)
        }
        .card(padding: 14, radius: 18)
    }
}
