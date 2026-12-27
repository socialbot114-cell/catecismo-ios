import SwiftUI

struct MyLibraryView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    @State private var quotePendingRemoval: Quote?
    @State private var notePendingRemoval: ParagraphNote?
    @State private var sharedPassage: SharedPassage?
    @State private var showsSettings = false
    /// Days per week the reader wants to read; 0 means no goal.
    @AppStorage("catecismo.weeklyGoal") private var weeklyGoal = 0

    private var favoriteGuides: [Guide] { library.guides.filter { library.isFavorite($0.id) } }

    /// The device calendar, but with week and weekday names in the in-app language.
    private var weekCalendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = locale
        return calendar
    }

    private var weeklyGoalCard: some View {
        let calendar = weekCalendar
        let days = library.activeDays(calendar: calendar)
        let symbols = calendar.veryShortWeekdaySymbols
        let activeCount = days.filter { $0.isActive }.count
        let goal = weeklyGoal
        let progress = library.catechismProgress
        return VStack(alignment: .leading, spacing: 14) {
            Text("Sua semana")
                .font(.headline)
                .foregroundStyle(CatecismoTheme.ink)

            HStack(spacing: 0) {
                ForEach(days.indices, id: \.self) { index in
                    WeekDayCircle(
                        symbol: symbols[calendar.component(.weekday, from: days[index].date) - 1],
                        isActive: days[index].isActive
                    )
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Dias de leitura nesta semana"))
            .accessibilityValue(Text(verbatim: L10n.format("%lld de %lld", locale, activeCount, days.count)))

            // Outside a Form a menu picker shows only its value, so the label is drawn beside it.
            HStack {
                Text("Meta semanal")
                    .font(.subheadline)
                    .foregroundStyle(CatecismoTheme.ink)
                Spacer(minLength: 8)
                Picker("Meta semanal", selection: $weeklyGoal) {
                    Text("Sem meta").tag(0)
                    ForEach([3, 5, 7], id: \.self) { count in
                        Text(verbatim: L10n.format("%lld dias", locale, count)).tag(count)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityIdentifier("weekly-goal-picker")
            }

            if goal > 0 {
                // Capped at the goal so that reaching it reads as "3 de 3", not "5 de 3".
                Text(verbatim: L10n.format("%lld de %lld dias nesta semana", locale, min(activeCount, goal), goal))
                    .font(.subheadline)
                    .foregroundStyle(CatecismoTheme.muted)
            }
            if progress.total > 0 {
                Text(verbatim: L10n.format("Catecismo: %lld de %lld seções concluídas", locale, progress.completed, progress.total))
                    .font(.subheadline)
                    .foregroundStyle(CatecismoTheme.muted)
            }
        }
        .card()
        .accessibilityIdentifier("weekly-goal-card")
    }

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

            weeklyGoalCard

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

            VStack(alignment: .leading, spacing: 12) {
                SectionHeading(title: "Notas")
                    .accessibilityIdentifier("my-library-notes-heading")
                if library.notes.isEmpty {
                    EmptyStateCard(symbol: "note.text", title: "Suas notas aparecerão aqui", message: "No leitor, toque em ··· para escrever uma nota sobre um parágrafo.")
                } else {
                    ForEach(library.sortedNotes) { note in
                        noteRow(note)
                    }
                }
            }
            .confirmationDialog(
                L10n.string("Excluir esta nota?", locale),
                isPresented: Binding(get: { notePendingRemoval != nil }, set: { if !$0 { notePendingRemoval = nil } }),
                titleVisibility: .visible,
                presenting: notePendingRemoval
            ) { note in
                Button("Excluir nota", role: .destructive) { library.removeNote(note) }
                Button("Cancelar", role: .cancel) {}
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

    /// "Catecismo §N" for a Catechism paragraph, otherwise the guide and chapter titles.
    private func noteSource(_ note: ParagraphNote, in guide: Guide) -> String {
        guard guide.chapters.indices.contains(note.chapter) else { return guide.title }
        let chapter = guide.chapters[note.chapter]
        if guide.isCatechism, chapter.paragraphs.indices.contains(note.paragraph),
           let number = CatechismText.number(of: chapter.paragraphs[note.paragraph]) {
            return "\(L10n.string("Catecismo", locale)) §\(number)"
        }
        return [guide.title, chapter.title].joined(separator: " · ")
    }

    private func noteRow(_ note: ParagraphNote) -> some View {
        let guide = library.guide(withID: note.guideID)
        return VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: note.text)
                .font(.system(.body, design: .serif))
                .lineSpacing(5)
                .foregroundStyle(CatecismoTheme.ink)
            HStack(spacing: 4) {
                if let guide {
                    NavigationLink(value: Route.guide(guide.id, ReadingPosition(chapter: note.chapter, paragraph: note.paragraph))) {
                        Label(noteSource(note, in: guide), systemImage: "arrow.up.right")
                            .labelStyle(TrailingIconLabelStyle())
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(CatecismoTheme.goldText)
                            .multilineTextAlignment(.leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Abrir o trecho no leitor"))
                    .accessibilityIdentifier("note-open-source")
                }
                Spacer(minLength: 8)
                Button(role: .destructive) { notePendingRemoval = note } label: {
                    Image(systemName: "trash")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("Excluir nota"))
            }
        }
        .card()
        .accessibilityIdentifier("note-row")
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

private struct WeekDayCircle: View {
    let symbol: String
    let isActive: Bool
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 24

    var body: some View {
        VStack(spacing: 6) {
            Text(verbatim: symbol)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(CatecismoTheme.muted)
            Circle()
                .fill(isActive ? CatecismoTheme.gold : Color.clear)
                .overlay {
                    Circle().strokeBorder(isActive ? CatecismoTheme.gold : CatecismoTheme.muted, lineWidth: 1.5)
                }
                .frame(width: size, height: size)
        }
        .frame(maxWidth: .infinity)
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
