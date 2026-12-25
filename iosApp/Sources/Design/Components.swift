import SwiftUI
import UIKit

extension View {
    /// Rounded paper surface used by every card.
    func card(padding: CGFloat = 18, radius: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CatecismoTheme.paper, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(CatecismoTheme.hairline, lineWidth: 1)
            }
    }
}

/// Scrollable screen with a comfortable reading width on large displays.
struct ScreenScroll<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    var maxWidth: CGFloat = 960
    var spacing: CGFloat = 26
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .frame(maxWidth: maxWidth, alignment: .leading)
            .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 18)
            .padding(.top, 14)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity)
        }
        .background(CatecismoTheme.canvas.ignoresSafeArea())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 18)
            .frame(minHeight: 50)
            .background(CatecismoTheme.accent, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .foregroundStyle(CatecismoTheme.onAccent)
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(CatecismoTheme.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(CatecismoTheme.accent)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.35)
    }
}

struct SectionHeading: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(CatecismoTheme.display(24))
                .foregroundStyle(CatecismoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(CatecismoTheme.muted)
            }
        }
    }
}

/// Small capitals label above titles.
struct Eyebrow: View {
    let text: Text
    var color = CatecismoTheme.goldText

    var body: some View {
        text
            .textCase(.uppercase)
            .font(.caption.weight(.bold))
            .tracking(0.9)
            .foregroundStyle(color)
    }
}

struct GuideCard: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let guide: Guide

    var body: some View {
        let progress = library.completion(for: guide)
        // Side by side normally; stacked at accessibility sizes, where a side column leaves too little width for the title.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))
        layout {
            ComponentArtwork(name: GuideArtwork.imageName(for: guide.id))
                .padding(6)
                .frame(width: 74, height: 84)
                .background(CatecismoTheme.canvas, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Eyebrow(text: Text(LocalizedStringKey(guide.category)))
                Text(guide.title)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(CatecismoTheme.ink)
                    .multilineTextAlignment(.leading)
                Text(guide.description)
                    .font(.footnote)
                    .foregroundStyle(CatecismoTheme.muted)
                    .multilineTextAlignment(.leading)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                if progress > 0 {
                    ProgressView(value: progress)
                        .tint(CatecismoTheme.gold)
                        .accessibilityLabel(Text("Progresso"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: progress >= 1 ? "checkmark.seal.fill" : "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(progress >= 1 ? CatecismoTheme.goldText : CatecismoTheme.muted)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? CGFloat.infinity : nil, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .card(padding: 14, radius: 22)
    }
}

/// One column on iPhone, two on iPad.
struct GuideGrid: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let guides: [Guide]

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: horizontalSizeClass == .regular ? 2 : 1)
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(guides) { guide in
                NavigationLink(value: Route.guide(guide.id, nil)) {
                    GuideCard(guide: guide)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("guide-card-\(guide.id)")
            }
        }
    }
}

struct EmptyStateCard: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))
        layout {
            // A minimum rather than a fixed size, so the symbol still fits its circle when the text size grows.
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(CatecismoTheme.goldText)
                .frame(minWidth: 44, minHeight: 44)
                .background(CatecismoTheme.canvas, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(CatecismoTheme.ink)
                Text(message).font(.footnote).foregroundStyle(CatecismoTheme.muted)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .card()
    }
}

/// Tappable "§123" chips that open the Catechism at that paragraph.
struct ReferenceChips: View {
    let references: [ParagraphReference]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(references) { reference in
                NavigationLink(value: Route.paragraph(reference.start)) {
                    Text(verbatim: reference.label)
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(CatecismoTheme.highlight, in: Capsule())
                        .foregroundStyle(CatecismoTheme.goldText)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("reference-\(reference.start)")
            }
        }
    }
}

/// Wraps children onto as many lines as needed.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, origin) in arrange(subviews, width: bounds.width).origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            widest = max(widest, x - spacing)
            lineHeight = max(lineHeight, size.height)
        }
        return (origins, CGSize(width: widest, height: y + lineHeight))
    }
}

struct ComponentArtwork: View {
    let name: String

    var body: some View {
        if let image = ComponentArtworkCache.image(named: name) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "book.closed.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(CatecismoTheme.gold)
                .padding(20)
        }
    }
}

/// Decoding the PNGs on every body evaluation was wasteful; keep each image once.
private enum ComponentArtworkCache {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(named name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Images"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: name as NSString)
        return image
    }
}

enum GuideArtwork {
    static func imageName(for guideID: String) -> String {
        switch guideID {
        case "credo-em-caminho", "liberdade-e-amor", "catecismo-parte-1": return "component-cross"
        case "sinais-da-graca", "conversao-diaria", "esperanca-que-sustenta", "catecismo-parte-3": return "component-dove"
        case "escola-da-oracao", "maria-e-o-sim", "catecismo-parte-4": return "component-rosary"
        case "a-igreja-viva", "catecismo-parte-2": return "component-church"
        default: return "component-book"
        }
    }
}
