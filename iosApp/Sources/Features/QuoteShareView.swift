import SwiftUI

struct SharedPassage: Identifiable {
    let text: String
    let source: String
    var id: String { source + text }
    var plainText: String { "“\(text)”\n— \(source)" }
}

/// Turns a passage into a picture that is ready to be sent to someone.
struct QuoteShareView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var image: Image?
    let passage: SharedPassage

    var body: some View {
        NavigationStack {
            ScrollView {
                QuoteCard(passage: passage, locale: locale)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .frame(maxWidth: 360)
                    .padding(18)
                    .frame(maxWidth: .infinity)
            }
            .background(CatecismoTheme.canvas.ignoresSafeArea())
            // Pinned, so a long passage or a short iPad sheet never hides the button.
            .safeAreaInset(edge: .bottom) {
                if let image {
                    ShareLink(item: image, preview: SharePreview(passage.source, image: image)) {
                        Label("Compartilhar", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(maxWidth: 360)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(CatecismoTheme.canvas)
                }
            }
            .navigationTitle(L10n.string("Compartilhar citação", locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .task { await render() }
    }

    @MainActor private func render() {
        let renderer = ImageRenderer(content: QuoteCard(passage: passage, locale: locale).frame(width: 360))
        renderer.scale = 3
        image = renderer.uiImage.map { Image(uiImage: $0) }
    }
}

/// Fixed colours: the picture looks the same whatever the appearance of the phone.
private struct QuoteCard: View {
    let passage: SharedPassage
    /// Passed in rather than read from the environment: the picture is rendered outside the sheet's environment.
    let locale: Locale

    private var fontSize: CGFloat {
        switch passage.text.count {
        case ..<220: return 21
        case ..<600: return 17
        default: return 13
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Image(systemName: "quote.opening")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(CatecismoTheme.gold)
                .accessibilityHidden(true)
            Text(verbatim: passage.text)
                .font(.system(size: fontSize, design: .serif))
                .lineSpacing(6)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Rectangle()
                .fill(CatecismoTheme.gold)
                .frame(width: 48, height: 2)
            Text(verbatim: passage.source)
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .foregroundStyle(CatecismoTheme.gold)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "book.closed")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(CatecismoTheme.gold)
                    .accessibilityHidden(true)
                Text(verbatim: L10n.string("Catecismo · app para iPhone e iPad", locale))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(.top, 4)
        }
        .accessibilityElement(children: .combine)
        .padding(30)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CatecismoTheme.heroGradient)
    }
}
