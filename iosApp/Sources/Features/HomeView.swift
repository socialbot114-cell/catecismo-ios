import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = Date()
    @State private var showsSettings = false

    let onOpenLibrary: () -> Void
    let onOpenPrayers: () -> Void

    private var catechismParts: [Guide] { library.guides.filter(\.isCatechism) }
    private var authoredGuides: [Guide] { library.guides.filter { !$0.isCatechism } }
    private var isPortuguese: Bool { AppLanguage.contentTag(for: locale) == "pt-BR" }

    private var greeting: LocalizedStringKey {
        switch Calendar.current.component(.hour, from: today) {
        case 5..<12: return "Bom dia"
        case 12..<18: return "Boa tarde"
        default: return "Boa noite"
        }
    }

    var body: some View {
        ScreenScroll {
            hero
            liturgicalBadge

            if let guide = library.continueReadingGuide {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: "Continue sua leitura", subtitle: "Retome de onde você parou")
                    NavigationLink(value: Route.guide(guide.id, nil)) {
                        GuideCard(guide: guide)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home-continue-reading")
                }
            }

            todaySection
            devotionShortcuts

            if !catechismParts.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeading(title: "Catecismo em quatro partes", subtitle: "Edição em português · leitura offline")
                    GuideGrid(guides: catechismParts)
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("home-catechism-section")
            }

            VStack(alignment: .leading, spacing: 14) {
                headingLayout {
                    SectionHeading(title: "Comece a ler", subtitle: "Guias breves para refletir no seu ritmo")
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: 8)
                    }
                    Button("Ver todos", action: onOpenLibrary)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("home-see-all-guides")
                }
                GuideGrid(guides: Array(authoredGuides.prefix(3)))
            }

            Text("Aplicativo independente e não oficial. Todo o conteúdo funciona offline.")
                .font(.footnote)
                .foregroundStyle(CatecismoTheme.muted)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .accessibilityIdentifier("screen-home")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SettingsButton(isPresented: $showsSettings)
            }
        }
        .sheet(isPresented: $showsSettings) { SettingsView() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = Date() }
        }
        .onAppear { today = Date() }
    }

    /// Liturgical season of `today`, from the device's own calendar. The mark is decorative; the text carries the meaning.
    private var liturgicalBadge: some View {
        let day = LiturgicalCalendar.day(for: today, calendar: Calendar.current)
        let title = L10n.string(day.season.titleKey, locale)
        let detail = liturgicalDetail(day)
        let label = detail.map { L10n.format("Tempo litúrgico: %@, %@", locale, title, $0) }
            ?? L10n.format("Tempo litúrgico: %@", locale, title)
        return HStack(spacing: 12) {
            // A bar rather than a dot, so the mark is not mistaken for a selection control.
            Capsule()
                .fill(CatecismoTheme.liturgical(day.color))
                .overlay { Capsule().stroke(CatecismoTheme.muted.opacity(0.5), lineWidth: 1) }
                .frame(width: 6)
                .frame(minHeight: 28, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(CatecismoTheme.ink)
                if let detail {
                    Text(verbatim: detail)
                        .font(.footnote)
                        .foregroundStyle(CatecismoTheme.muted)
                }
            }
            Spacer(minLength: 0)
        }
        // The bar takes the height of the text beside it.
        .fixedSize(horizontal: false, vertical: true)
        .card(padding: 14, radius: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier("liturgical-season")
    }

    /// The named day (such as "Domingo de Ramos") or the week of the season, in the app language.
    private func liturgicalDetail(_ day: LiturgicalDay) -> String? {
        if let specialKey = day.specialKey { return L10n.string(specialKey, locale) }
        if let week = day.week, let key = day.season.weekKey { return L10n.format(key, locale, week) }
        return nil
    }

    /// Side by side normally; stacked at accessibility sizes, where the title needs the full width.
    private var heroLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(spacing: 8))
    }

    private var headingLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
    }

    private var shortcutsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            heroLayout {
                VStack(alignment: .leading, spacing: 12) {
                    Eyebrow(text: Text(greeting), color: CatecismoTheme.gold)
                    Text("Catecismo")
                        .font(CatecismoTheme.display(horizontalSizeClass == .regular ? 38 : 32))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text("Conheça a fé, um passo por vez.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                ComponentArtwork(name: "component-book")
                    .frame(width: horizontalSizeClass == .regular ? 200 : 110, height: horizontalSizeClass == .regular ? 180 : 124)
                    .accessibilityHidden(true)
            }

            Button(action: onOpenLibrary) {
                Label("Explorar a biblioteca", systemImage: "arrow.right")
                    .font(.subheadline.weight(.semibold))
                    // Two lines at accessibility text sizes instead of truncating "Explorar a bib…".
                    .lineLimit(1...2)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(CatecismoTheme.gold, in: Capsule())
                    .foregroundStyle(CatecismoTheme.navyDeep)
            }
            .buttonStyle(.plain)
        }
        .padding(horizontalSizeClass == .regular ? 28 : 20)
        .background(CatecismoTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: CatecismoTheme.navyDeep.opacity(0.18), radius: 18, x: 0, y: 10)
    }

    @ViewBuilder private var todaySection: some View {
        let reflection = Daily.reflection(on: today, guides: library.guides)
        // The Catechism is in Portuguese, so its paragraph of the day is offered only in that language.
        let number = Daily.paragraphNumber(on: today)
        let location = isPortuguese ? library.location(ofParagraph: number) : nil

        if reflection != nil || location != nil {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeading(title: "Para hoje")

                if let location {
                    let text = location.guide.chapters[location.position.chapter].paragraphs[location.position.paragraph]
                    NavigationLink(value: Route.paragraph(number)) {
                        VStack(alignment: .leading, spacing: 10) {
                            Eyebrow(text: Text(verbatim: "§\(number)"))
                            Text(verbatim: CatechismText.displayText(of: text))
                                .font(.system(.body, design: .serif))
                                .foregroundStyle(CatecismoTheme.ink)
                                .lineSpacing(5)
                                .lineLimit(5)
                                .multilineTextAlignment(.leading)
                            Label("Ler no Catecismo", systemImage: "arrow.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(CatecismoTheme.accent)
                        }
                        .accessibilityElement(children: .combine)
                        .card()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home-daily-paragraph")
                }

                if let reflection {
                    NavigationLink(value: Route.guide(reflection.guide.id, ReadingPosition(chapter: reflection.chapter, paragraph: 0))) {
                        VStack(alignment: .leading, spacing: 10) {
                            Eyebrow(text: Text("Para refletir"))
                            Text(verbatim: reflection.question)
                                .font(.system(.title3, design: .serif))
                                .foregroundStyle(CatecismoTheme.ink)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Label(reflection.guide.title, systemImage: "arrow.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(CatecismoTheme.accent)
                        }
                        .accessibilityElement(children: .combine)
                        .card()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home-daily-reflection")
                }
            }
        }
    }

    private var devotionShortcuts: some View {
        shortcutsLayout {
            NavigationLink(value: Route.rosary) {
                shortcut(
                    artwork: "component-rosary",
                    title: "Santo Terço",
                    detail: library.prayerBook.mysterySet(Rosary.mysterySetID(on: today))?.title ?? ""
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home-rosary")

            Button(action: onOpenPrayers) {
                shortcut(artwork: "component-dove", title: "Orações", detail: L10n.string("As preces de sempre", locale))
            }
            .buttonStyle(.plain)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func shortcut(artwork: String, title: LocalizedStringKey, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ComponentArtwork(name: artwork)
                .frame(height: 76)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(.headline, design: .serif))
                .foregroundStyle(CatecismoTheme.ink)
            Text(verbatim: detail)
                .font(.footnote)
                .foregroundStyle(CatecismoTheme.muted)
                .multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
        .frame(maxHeight: .infinity, alignment: .top)
        .card(padding: 14, radius: 22)
    }
}
