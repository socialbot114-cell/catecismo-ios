import StoreKit
import SwiftUI
import UIKit

struct RosaryView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    @AppStorage(ReaderTextSize.preferenceKey) private var textSizeSelection = ReaderTextSize.standard.rawValue
    @AppStorage(ReaderLineSpacing.preferenceKey) private var lineSpacingSelection = ReaderLineSpacing.standard.rawValue
    @AppStorage(ReaderLetterSpacing.preferenceKey) private var letterSpacingSelection = ReaderLetterSpacing.standard.rawValue
    /// "day|mystery set|step", so an interrupted Rosary can be resumed on the same day.
    @AppStorage("catecismo.rosary") private var savedState = ""
    @AppStorage(ReviewPrompt.versionKey) private var reviewPromptVersion = ""
    @State private var setID = Rosary.mysterySetID(on: Date())
    @State private var index = 0
    @State private var finished = false

    private let steps = Rosary.steps()
    private var step: RosaryStep { steps[min(index, steps.count - 1)] }
    private var mysterySet: MysterySet? { library.prayerBook.mysterySet(setID) }
    private var textSize: ReaderTextSize { ReaderTextSize(rawValue: textSizeSelection) ?? .standard }
    private var lineSpacing: ReaderLineSpacing { ReaderLineSpacing(rawValue: lineSpacingSelection) ?? .standard }
    private var letterSpacing: ReaderLetterSpacing { ReaderLetterSpacing(rawValue: letterSpacingSelection) ?? .standard }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ProgressView(value: finished ? 1 : Double(index) / Double(steps.count))
                        .tint(CatecismoTheme.gold)
                        .accessibilityLabel(Text("Progresso"))
                        .id("top")

                    if finished {
                        completion
                    } else {
                        if let decade = step.decade, let mystery = mysterySet?.items[decade] {
                            mysteryCard(mystery, decade: decade)
                        }
                        if let bead = step.bead, let count = step.beadCount {
                            beads(bead, of: count)
                        }
                        prayerCard
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .padding(18)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: index) { proxy.scrollTo("top", anchor: .top) }
            // On the scroll view only, so the bottom buttons keep their own identifiers.
            .accessibilityIdentifier("screen-rosary")
        }
        .background(CatecismoTheme.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if !finished { controls }
        }
        .navigationTitle(mysterySet?.title ?? L10n.string("Santo Terço", locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Mistérios", selection: $setID) {
                        ForEach(library.prayerBook.mysteries) { set in
                            Text(verbatim: set.title).tag(set.id)
                        }
                    }
                    Button { restart() } label: { Label("Recomeçar", systemImage: "arrow.counterclockwise") }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel(Text("Opções do terço"))
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: index)
        .sensoryFeedback(.success, trigger: finished)
        .onAppear {
            // Hands are busy while praying: keep the screen on.
            UIApplication.shared.isIdleTimerDisabled = true
            restore()
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: setID) { oldValue, newValue in
            if oldValue != newValue, !savedState.contains("|\(newValue)|") { restart() }
        }
    }

    private func mysteryCard(_ mystery: Mystery, decade: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: Text("\(decade + 1)º mistério"), color: CatecismoTheme.gold)
            Text(verbatim: mystery.title)
                .font(CatecismoTheme.display(24))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: mystery.meditation)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            Text(verbatim: mystery.reference)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CatecismoTheme.heroGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func beads(_ current: Int, of count: Int) -> some View {
        HStack(spacing: 8) {
            ForEach(1...count, id: \.self) { bead in
                Circle()
                    .fill(bead <= current ? CatecismoTheme.gold : CatecismoTheme.hairline)
                    .frame(maxWidth: 22, maxHeight: 22)
                    .aspectRatio(1, contentMode: .fit)
                    .scaleEffect(bead == current ? 1.15 : 1)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .snappy, value: current)
        .accessibilityElement()
        .accessibilityLabel(Text("Conta \(current) de \(count)"))
    }

    @ViewBuilder private var prayerCard: some View {
        if let prayer = library.prayerBook.prayer(step.prayerID) {
            VStack(alignment: .leading, spacing: 14) {
                Text(verbatim: prayer.title)
                    .font(CatecismoTheme.display(22))
                    .foregroundStyle(CatecismoTheme.ink)
                ForEach(prayer.paragraphs, id: \.self) { paragraph in
                    Text(verbatim: paragraph)
                        .font(textSize.font)
                        .tracking(letterSpacing.tracking)
                        .lineSpacing(lineSpacing.points)
                        .foregroundStyle(CatecismoTheme.ink)
                }
            }
            .card(padding: 20, radius: 22)
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button { move(by: -1) } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(index == 0)
            .accessibilityLabel(Text("Voltar"))
            .accessibilityIdentifier("rosary-back")

            Button { move(by: 1) } label: {
                Text(index == steps.count - 1 ? "Concluir" : "Próxima")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("rosary-next")
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        // Same colour as the page: a material bar bleeds under the iPad sidebar.
        .background(CatecismoTheme.canvas)
    }

    private var completion: some View {
        VStack(spacing: 14) {
            ComponentArtwork(name: "component-dove")
                .frame(height: 150)
                .accessibilityHidden(true)
            Text("Terço concluído")
                .font(CatecismoTheme.display(27))
                .foregroundStyle(CatecismoTheme.ink)
            Text("Que a paz permaneça com você.")
                .font(.subheadline)
                .foregroundStyle(CatecismoTheme.muted)
            Button("Rezar novamente") { restart() }
                .buttonStyle(SecondaryButtonStyle())
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 30)
    }

    private func move(by offset: Int) {
        let next = index + offset
        if next >= steps.count {
            finished = true
            savedState = ""
            library.markActiveDay()
            ReviewPrompt.requestIfAppropriate(lastVersion: $reviewPromptVersion) { requestReview() }
            return
        }
        index = max(next, 0)
        savedState = "\(LibraryViewModel.dayKey(Date()))|\(setID)|\(index)"
    }

    private func restart() {
        index = 0
        finished = false
        savedState = ""
    }

    private func restore() {
        let parts = savedState.split(separator: "|").map(String.init)
        guard parts.count == 3, parts[0] == LibraryViewModel.dayKey(Date()),
              let saved = Int(parts[2]), steps.indices.contains(saved) else { return }
        index = saved
        setID = parts[1]
    }
}
