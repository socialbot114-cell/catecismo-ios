import SwiftUI

struct PrayersView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let groups: [(id: String, title: LocalizedStringKey)] = [
        ("essential", "Essenciais"),
        ("daily", "No dia a dia"),
        ("marian", "Marianas"),
    ]

    var body: some View {
        ScreenScroll {
            NavigationLink(value: Route.rosary) { rosaryCard }
                .buttonStyle(.plain)
                .accessibilityIdentifier("prayers-rosary")

            let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: horizontalSizeClass == .regular ? 2 : 1)
            ForEach(groups, id: \.id) { group in
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: group.title)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(library.prayerBook.prayers.filter { $0.group == group.id }) { prayer in
                            NavigationLink(value: Route.prayer(prayer.id)) {
                                PrayerRow(prayer: prayer)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("prayer-\(prayer.id)")
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("screen-prayers")
    }

    /// Artwork beside the text normally; below it at accessibility sizes, where the text needs the width.
    private var rosaryLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    private var rosaryCard: some View {
        let today = library.prayerBook.mysterySet(Rosary.mysterySetID(on: Date()))
        return rosaryLayout {
            VStack(alignment: .leading, spacing: 10) {
                Eyebrow(text: Text("Santo Terço"), color: CatecismoTheme.gold)
                Text(verbatim: today?.title ?? "")
                    .font(CatecismoTheme.display(27))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Reze passo a passo, conta por conta.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.86))
                    .multilineTextAlignment(.leading)
                Label("Começar", systemImage: "arrow.right")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 15)
                    .padding(.vertical, 10)
                    .background(CatecismoTheme.gold, in: Capsule())
                    .foregroundStyle(CatecismoTheme.navyDeep)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ComponentArtwork(name: "component-rosary")
                .frame(width: 104, height: 170)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .padding(20)
        .background(CatecismoTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

struct PrayerRow: View {
    let prayer: Prayer

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: prayer.title)
                .font(.system(.headline, design: .serif))
                .foregroundStyle(CatecismoTheme.ink)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(CatecismoTheme.muted)
                .accessibilityHidden(true)
        }
        .card(padding: 16, radius: 18)
    }
}

struct PrayerView: View {
    @Environment(\.locale) private var locale
    @AppStorage(ReaderTextSize.preferenceKey) private var textSizeSelection = ReaderTextSize.standard.rawValue
    @AppStorage(ReaderLineSpacing.preferenceKey) private var lineSpacingSelection = ReaderLineSpacing.standard.rawValue
    @AppStorage(ReaderLetterSpacing.preferenceKey) private var letterSpacingSelection = ReaderLetterSpacing.standard.rawValue
    @StateObject private var speech = SpeechReader()
    let prayer: Prayer

    private var textSize: ReaderTextSize { ReaderTextSize(rawValue: textSizeSelection) ?? .standard }
    private var lineSpacing: ReaderLineSpacing { ReaderLineSpacing(rawValue: lineSpacingSelection) ?? .standard }
    private var letterSpacing: ReaderLetterSpacing { ReaderLetterSpacing(rawValue: letterSpacingSelection) ?? .standard }

    var body: some View {
        ScreenScroll(maxWidth: 760, spacing: 18) {
            Text(verbatim: prayer.title)
                .font(CatecismoTheme.display(32))
                .foregroundStyle(CatecismoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(prayer.paragraphs.enumerated()), id: \.offset) { index, paragraph in
                    let isRead = speech.isActive && speech.currentParagraphIndex == index
                    Text(verbatim: paragraph)
                        .font(textSize.font)
                        .tracking(letterSpacing.tracking)
                        .lineSpacing(lineSpacing.points)
                        .foregroundStyle(CatecismoTheme.ink)
                        .textSelection(.enabled)
                        .padding(isRead ? 8 : 0)
                        .background(isRead ? CatecismoTheme.highlight : .clear, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .card(padding: 22, radius: 24)

            Button {
                if speech.isActive {
                    speech.stop()
                } else {
                    speech.speak(prayer.paragraphs, sourceKey: prayer.id, title: prayer.title, subtitle: L10n.string("Orações", locale))
                }
            } label: {
                Label(speech.isActive ? "Parar" : "Ouvir", systemImage: speech.isActive ? "stop.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .navigationTitle(L10n.string("Orações", locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: ([prayer.title] + prayer.paragraphs).joined(separator: "\n\n")) {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel(Text("Compartilhar"))
            }
        }
        .onAppear { speech.setLanguage(AppLanguage.contentTag(for: locale)) }
        .onDisappear { speech.stop() }
        .accessibilityIdentifier("screen-prayer")
    }
}
