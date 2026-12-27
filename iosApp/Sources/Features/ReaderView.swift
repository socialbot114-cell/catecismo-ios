import StoreKit
import SwiftUI
import UIKit

struct ReaderView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(ReaderTextSize.preferenceKey) private var textSizeSelection = ReaderTextSize.standard.rawValue
    @AppStorage(ReaderLineSpacing.preferenceKey) private var lineSpacingSelection = ReaderLineSpacing.standard.rawValue
    @AppStorage(ReaderLetterSpacing.preferenceKey) private var letterSpacingSelection = ReaderLetterSpacing.standard.rawValue
    @AppStorage(ReaderMargins.preferenceKey) private var marginsSelection = ReaderMargins.standard.rawValue
    @AppStorage(ReviewPrompt.versionKey) private var reviewPromptVersion = ""
    @AppStorage(SpeechReader.autoAdvanceKey) private var continuesToNextChapter = true
    @StateObject private var speech = SpeechReader()
    @State private var selectedChapter = 0
    @State private var visibleParagraphs: Set<Int> = []
    @State private var didRestore = false
    @State private var scrollRequest: ScrollRequest?
    @State private var highlightedParagraph: Int?
    @State private var sessionStart: Date?
    @State private var quoteSavedCount = 0
    @State private var showsChapters = false
    @State private var sharedPassage: SharedPassage?
    @State private var editedNote: NoteTarget?
    @State private var showsGuideCompleted = false
    @State private var showsVoiceHelp = false

    let guide: Guide
    var target: ReadingPosition? = nil

    private struct ScrollRequest: Equatable {
        let id = UUID()
        /// nil scrolls to the top of the chapter.
        let paragraph: Int?
        var animated = false
    }

    private static let chapterTopID = "chapter-top"
    private var textSize: ReaderTextSize { ReaderTextSize(rawValue: textSizeSelection) ?? .standard }
    private var lineSpacing: ReaderLineSpacing { ReaderLineSpacing(rawValue: lineSpacingSelection) ?? .standard }
    private var letterSpacing: ReaderLetterSpacing { ReaderLetterSpacing(rawValue: letterSpacingSelection) ?? .standard }
    private var margins: ReaderMargins { ReaderMargins(rawValue: marginsSelection) ?? .standard }
    private var speechKey: String { narrationKey(selectedChapter) }
    private var isSpeechForThisChapter: Bool { speech.sourceKey == speechKey && speech.isActive }
    private var topVisibleParagraph: Int { visibleParagraphs.min() ?? 0 }

    private var chapter: Chapter? {
        guard guide.chapters.indices.contains(selectedChapter) else { return nil }
        return guide.chapters[selectedChapter]
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    guideHeader
                    contextDisclosure
                    if let chapter {
                        reader(chapter)
                    }
                }
                .frame(maxWidth: margins.maxWidth, alignment: .leading)
                .padding(.horizontal, margins.horizontalPadding(regular: horizontalSizeClass == .regular))
                .padding(.top, 12)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity)
            }
            .background(CatecismoTheme.canvas.ignoresSafeArea())
            // Before the inset, so the player buttons keep their own identifiers.
            .accessibilityIdentifier("screen-reader")
            .safeAreaInset(edge: .bottom) {
                if isSpeechForThisChapter { miniPlayer }
            }
            .navigationTitle(L10n.string("Leitura", locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { readerToolbar }
            .sheet(isPresented: $showsChapters) { chapterList }
            .sheet(item: $sharedPassage) { passage in
                QuoteShareView(passage: passage)
                    .environment(\.locale, locale)
            }
            .sheet(item: $editedNote) { target in
                NoteEditorView(target: target)
                    .environment(\.locale, locale)
            }
            .alert(L10n.string("Guia concluído", locale), isPresented: $showsGuideCompleted) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: L10n.format("Você concluiu “%@”.", locale, guide.title))
            }
            .alert(L10n.string("Como baixar vozes melhores", locale), isPresented: $showsVoiceHelp) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: L10n.string("Abra Ajustes › Acessibilidade › Conteúdo Falado › Vozes, escolha Português (Brasil) e baixe uma voz “Aprimorada” ou “Premium”. Depois volte ao Catecismo e escolha a voz em Opções de leitura › Voz.", locale))
            }
            .sensoryFeedback(.success, trigger: quoteSavedCount)
            .onAppear {
                // The Catechism is Portuguese in every UI language, so the voice follows the text, not the interface.
                speech.setLanguage(guide.contentLanguage)
                speech.onFinishedAll = { continueInNextChapter() }
                sessionStart = Date()
                restorePositionIfNeeded()
            }
            .onDisappear {
                // The hook captures this view; clearing it avoids a reference cycle with the speech reader.
                speech.onFinishedAll = nil
                speech.stop()
                saveReadingState()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    if sessionStart == nil { sessionStart = Date() }
                } else {
                    saveReadingState()
                }
            }
            .onChange(of: selectedChapter) { oldValue, _ in
                if speech.sourceKey == "\(guide.storageKey)#\(oldValue)" { speech.stop() }
                visibleParagraphs = []
                if scrollRequest == nil {
                    highlightedParagraph = nil
                    scrollRequest = ScrollRequest(paragraph: nil)
                    library.savePosition(ReadingPosition(chapter: selectedChapter, paragraph: 0), for: guide)
                }
            }
            .onChange(of: scrollRequest) { _, request in
                guard let request else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    let destination = request.paragraph.map(paragraphScrollID) ?? Self.chapterTopID
                    if request.animated && !reduceMotion {
                        withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(destination, anchor: .top) }
                    } else {
                        proxy.scrollTo(destination, anchor: .top)
                    }
                    if scrollRequest == request { scrollRequest = nil }
                }
            }
            .onChange(of: speech.currentParagraphIndex) { _, index in
                guard isSpeechForThisChapter, index >= 0, !visibleParagraphs.contains(index) || index == visibleParagraphs.max() else { return }
                scrollRequest = ScrollRequest(paragraph: index, animated: true)
            }
        }
    }

    // MARK: - Chapters

    private var chapterList: some View {
        ChapterListView(guide: guide, isWide: horizontalSizeClass == .regular, selectedChapter: $selectedChapter) { showsChapters = false }
            .environment(\.locale, locale)
    }

    // MARK: - Header

    private var guideHeader: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 9) {
                Eyebrow(text: Text(LocalizedStringKey(guide.category)), color: CatecismoTheme.gold)
                Text(guide.title)
                    .font(CatecismoTheme.display(28))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(guide.description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.84))
                    .fixedSize(horizontal: false, vertical: true)
                ProgressView(value: library.completion(for: guide))
                    .tint(CatecismoTheme.gold)
                    .background(.white.opacity(0.14), in: Capsule())
                    .accessibilityLabel(Text("Progresso"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ComponentArtwork(name: GuideArtwork.imageName(for: guide.id))
                .frame(width: horizontalSizeClass == .regular ? 160 : 92, height: horizontalSizeClass == .regular ? 170 : 120)
                .accessibilityHidden(true)
        }
        .padding(20)
        .background(CatecismoTheme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var contextDisclosure: some View {
        DisclosureGroup {
            Text(guide.context)
                .font(.subheadline)
                .foregroundStyle(CatecismoTheme.muted)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        } label: {
            Label(guide.isCatechism ? "Sobre esta edição" : "Contexto do guia", systemImage: "info.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CatecismoTheme.accent)
        }
        .card(padding: 16, radius: 18)
    }

    @ToolbarContentBuilder private var readerToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { library.toggleFavorite(guide.id) } label: {
                Image(systemName: library.isFavorite(guide.id) ? "heart.fill" : "heart")
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(library.isFavorite(guide.id) ? "Remover dos favoritos" : "Adicionar aos favoritos")
            .accessibilityIdentifier("guide-favorite-button")

            Menu {
                Picker(selection: $textSizeSelection) {
                    ForEach(ReaderTextSize.allCases) { size in
                        Text(size.title).tag(size.rawValue)
                    }
                } label: {
                    Label("Tamanho do texto", systemImage: "textformat.size")
                }
                .pickerStyle(.menu)

                Picker(selection: $lineSpacingSelection) {
                    ForEach(ReaderLineSpacing.allCases) { spacing in
                        Text(spacing.title).tag(spacing.rawValue)
                    }
                } label: {
                    Label("Espaçamento entre linhas", systemImage: "line.3.horizontal")
                }
                .pickerStyle(.menu)

                Picker(selection: $letterSpacingSelection) {
                    ForEach(ReaderLetterSpacing.allCases) { spacing in
                        Text(spacing.title).tag(spacing.rawValue)
                    }
                } label: {
                    Label("Espaçamento entre letras", systemImage: "character")
                }
                .pickerStyle(.menu)

                Picker(selection: $marginsSelection) {
                    ForEach(ReaderMargins.allCases) { margin in
                        Text(margin.title).tag(margin.rawValue)
                    }
                } label: {
                    Label("Margens", systemImage: "rectangle.portrait")
                }
                .pickerStyle(.menu)

                Picker(selection: Binding(get: { speech.rate }, set: { speech.setRate($0) })) {
                    ForEach(SpeechRate.allCases) { rate in
                        Text(verbatim: rate.label).tag(rate)
                    }
                } label: {
                    Label("Velocidade da voz", systemImage: "speedometer")
                }
                .pickerStyle(.menu)

                Picker(selection: Binding(get: { speech.sleepTimer }, set: { speech.setSleepTimer($0) })) {
                    ForEach(SleepTimerOption.allCases) { option in
                        Text(verbatim: option.title(locale)).tag(option)
                    }
                } label: {
                    Label("Timer de sono", systemImage: "moon.zzz")
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("sleep-timer-picker")

                Picker(selection: Binding(
                    get: { speech.selectedVoiceIdentifier ?? "" },
                    set: { identifier in
                        if let voice = speech.voices.first(where: { $0.identifier == identifier }) {
                            speech.chooseVoice(voice)
                        } else {
                            speech.useDefaultVoice()
                        }
                    }
                )) {
                    Text("Voz padrão").tag("")
                    ForEach(speech.voices, id: \.identifier) { voice in
                        Text(verbatim: voice.name).tag(voice.identifier)
                    }
                } label: {
                    Label("Voz", systemImage: "person.wave.2")
                }
                .pickerStyle(.menu)

                Toggle(isOn: $continuesToNextChapter) {
                    Label("Continuar no próximo capítulo", systemImage: "forward.end")
                }
                .accessibilityIdentifier("auto-advance-toggle")

                Button { showsVoiceHelp = true } label: {
                    Label("Como baixar vozes melhores", systemImage: "info.circle")
                }
                .accessibilityIdentifier("voice-help-button")
            } label: {
                Image(systemName: "textformat.size")
            }
            .accessibilityLabel("Opções de leitura")
            .accessibilityIdentifier("reader-options-button")
        }
    }

    // MARK: - Chapter

    private func reader(_ chapter: Chapter) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Eyebrow(
                        text: Text(verbatim: L10n.format(guide.isCatechism ? "Seção %lld de %lld" : "Capítulo %lld de %lld", locale, selectedChapter + 1, guide.chapterCount)),
                        color: CatecismoTheme.muted
                    )
                    Text(chapter.title)
                        .font(CatecismoTheme.display(24))
                        .foregroundStyle(CatecismoTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("selected-chapter-title")
                }
                Spacer(minLength: 4)
                Button { showsChapters = true } label: {
                    Image(systemName: "list.bullet")
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityLabel("Escolher capítulo")
                .accessibilityIdentifier("chapter-picker-button")
            }
            .id(Self.chapterTopID)

            Button { togglePlayback(chapter) } label: {
                let isPlaying = isSpeechForThisChapter && speech.isSpeaking
                let isPaused = isSpeechForThisChapter && speech.isPaused
                Label(isPlaying ? "Pausar" : isPaused ? "Continuar" : "Ouvir", systemImage: isPlaying ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SecondaryButtonStyle())
            .accessibilityIdentifier("speech-play-button")

            LazyVStack(alignment: .leading, spacing: 26) {
                ForEach(chapter.paragraphs.indices, id: \.self) { offset in
                    paragraphRow(chapter.paragraphs[offset], offset: offset)
                }
            }

            if let questions = chapter.reflectionQuestions, !questions.isEmpty {
                reflection(questions)
            }

            chapterFooter
        }
        .card(padding: 20, radius: 24)
    }

    private func paragraphRow(_ paragraph: String, offset: Int) -> some View {
        let number = guide.isCatechism ? CatechismText.number(of: paragraph) : nil
        let text = guide.isCatechism ? CatechismText.displayText(of: paragraph) : paragraph
        let references = guide.isCatechism
            ? CatechismText.relatedNumbers(in: paragraph).map { ParagraphReference(start: $0) }
            : CatechismText.citedReferences(in: paragraph)
        let isQuoted = library.hasQuote(guideID: guide.id, text: paragraph)
        let isHighlighted = (isSpeechForThisChapter && speech.currentParagraphIndex == offset) || highlightedParagraph == offset
        let passage = SharedPassage(text: text, source: source(number: number))
        let noteTarget = NoteTarget(
            guideID: guide.id,
            chapter: selectedChapter,
            paragraph: offset,
            paragraphText: text,
            note: library.note(guideID: guide.id, chapter: selectedChapter, paragraph: offset)
        )

        let actions = paragraphActions(paragraph, offset: offset, passage: passage, isQuoted: isQuoted, noteTarget: noteTarget)
        let paragraphText = Text(verbatim: text)
            .font(textSize.font)
            .tracking(letterSpacing.tracking)
            .foregroundStyle(CatecismoTheme.ink)
            .lineSpacing(lineSpacing.points)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(number.map { "catechism-paragraph-\($0)" } ?? "reader-paragraph-\(selectedChapter)-\(offset)")
            // The same actions as the paragraph menu, so VoiceOver users find them in the Actions rotor.
            .accessibilityAction(named: Text(isQuoted ? "Remover citação" : "Salvar como citação")) {
                if isQuoted {
                    library.removeQuote(guideID: guide.id, text: paragraph)
                } else {
                    saveQuote(paragraph, offset: offset)
                }
            }
            .accessibilityAction(named: Text(noteTarget.note == nil ? "Adicionar nota" : "Editar nota")) { editedNote = noteTarget }
            .accessibilityAction(named: Text("Compartilhar como imagem")) { sharedPassage = passage }
            .accessibilityAction(named: Text("Copiar")) { UIPasteboard.general.string = passage.plainText }

        return VStack(alignment: .leading, spacing: 10) {
            if let number {
                HStack(alignment: .center) {
                    Text(verbatim: "§\(number)")
                        .font(.footnote.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(CatecismoTheme.goldText)
                    Spacer(minLength: 0)
                    actions
                }
                paragraphText
            } else {
                HStack(alignment: .top, spacing: 2) {
                    paragraphText
                    actions
                }
            }

            if let note = noteTarget.note {
                InlineParagraphNote(note: note) { editedNote = noteTarget }
            }

            if !references.isEmpty {
                ReferenceChips(references: references)
            }
        }
        .padding(isHighlighted ? 10 : 0)
        .background(isHighlighted ? CatecismoTheme.highlight : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .id(paragraphScrollID(offset))
        .onAppear { visibleParagraphs.insert(offset) }
        .onDisappear { visibleParagraphs.remove(offset) }
    }

    /// The icon doubles as the "already saved" marker.
    private func paragraphActions(_ paragraph: String, offset: Int, passage: SharedPassage, isQuoted: Bool, noteTarget: NoteTarget) -> some View {
        Menu {
            if isQuoted {
                Button(role: .destructive) { library.removeQuote(guideID: guide.id, text: paragraph) } label: {
                    Label("Remover citação", systemImage: "bookmark.slash")
                }
            } else {
                Button { saveQuote(paragraph, offset: offset) } label: {
                    Label("Salvar como citação", systemImage: "bookmark")
                }
            }
            Button { editedNote = noteTarget } label: {
                Label(noteTarget.note == nil ? "Adicionar nota" : "Editar nota", systemImage: "note.text")
            }
            Button { sharedPassage = passage } label: {
                Label("Compartilhar como imagem", systemImage: "photo")
            }
            ShareLink(item: passage.plainText) {
                Label("Compartilhar texto", systemImage: "square.and.arrow.up")
            }
            Button { UIPasteboard.general.string = passage.plainText } label: {
                Label("Copiar", systemImage: "doc.on.doc")
            }
        } label: {
            Image(systemName: isQuoted ? "bookmark.fill" : "ellipsis")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isQuoted ? CatecismoTheme.gold : CatecismoTheme.muted)
                .frame(width: 34, height: 30)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(isQuoted ? "Citação salva" : "Ações do parágrafo"))
        .accessibilityHint(Text(verbatim: String(passage.text.prefix(80))))
        .accessibilityIdentifier("paragraph-actions")
    }

    /// Shared by the paragraph menu and its VoiceOver action.
    private func saveQuote(_ paragraph: String, offset: Int) {
        if library.addQuote(guideID: guide.id, text: paragraph, chapterIndex: selectedChapter, paragraphIndex: offset) {
            quoteSavedCount += 1
        }
    }

    private func reflection(_ questions: [String]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Para refletir", systemImage: "sparkle")
                .font(.headline)
                .foregroundStyle(CatecismoTheme.accent)
            Text("Leve estas perguntas para sua oração ou conversa.")
                .font(.subheadline)
                .foregroundStyle(CatecismoTheme.muted)
            ForEach(Array(questions.enumerated()), id: \.offset) { _, question in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "diamond.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(CatecismoTheme.gold)
                        .accessibilityHidden(true)
                    Text(verbatim: question)
                        .font(textSize.font)
                        .tracking(letterSpacing.tracking)
                        .lineSpacing(lineSpacing.points)
                        .foregroundStyle(CatecismoTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CatecismoTheme.canvas, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("reflection-questions")
    }

    private var chapterFooter: some View {
        let isLast = selectedChapter + 1 >= guide.chapterCount
        return VStack(spacing: 10) {
            Button { completeCurrentChapter() } label: {
                Label(isLast ? "Concluir leitura" : "Concluir e avançar", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("complete-chapter-button")

            HStack {
                Button { selectedChapter -= 1 } label: { Label("Anterior", systemImage: "chevron.left") }
                    .disabled(selectedChapter == 0)
                Spacer()
                Button { selectedChapter += 1 } label: {
                    Label("Seguinte", systemImage: "chevron.right")
                        .labelStyle(TrailingIconLabelStyle())
                }
                .disabled(isLast)
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .padding(.top, 4)
    }

    // MARK: - Narration

    private func narrationKey(_ index: Int) -> String { "\(guide.storageKey)#\(index)" }

    private func togglePlayback(_ chapter: Chapter) {
        if isSpeechForThisChapter {
            speech.togglePlayPause()
            return
        }
        speakChapter(chapter, at: selectedChapter, startAt: topVisibleParagraph)
    }

    private func speakChapter(_ chapter: Chapter, at index: Int, startAt: Int) {
        let paragraphs = guide.isCatechism ? chapter.paragraphs.map(CatechismText.displayText) : chapter.paragraphs
        speech.speak(
            paragraphs + (chapter.reflectionQuestions ?? []),
            startAt: startAt,
            sourceKey: narrationKey(index),
            title: chapter.title,
            subtitle: guide.title
        )
    }

    /// Called by the speech reader when the last paragraph of the chapter ends. Returns false to stop narration.
    private func continueInNextChapter() -> Bool {
        let next = selectedChapter + 1
        guard SpeechReader.shouldAutoAdvance(
            isLastParagraph: true,
            hasNextChapter: guide.chapters.indices.contains(next),
            autoAdvance: continuesToNextChapter,
            timer: speech.sleepTimer
        ) else { return false }
        completeCurrentChapter()
        // Starts with the next chapter's key, so the chapter change that follows does not stop this narration.
        speakChapter(guide.chapters[next], at: next, startAt: 0)
        return true
    }

    private var miniPlayer: some View {
        HStack(spacing: 6) {
            playerButton("backward.fill", label: "Parágrafo anterior") { speech.previous() }
                .disabled(speech.currentParagraphIndex <= 0)
            playerButton(speech.isSpeaking ? "pause.fill" : "play.fill", label: speech.isSpeaking ? "Pausar" : "Continuar") {
                speech.togglePlayPause()
            }
            playerButton("forward.fill", label: "Próximo parágrafo") { speech.next() }
                .disabled(speech.currentParagraphIndex + 1 >= speech.totalParagraphs)
            Spacer(minLength: 4)
            playerStatus
            Spacer(minLength: 4)
            playerButton("xmark", label: "Parar narração") { speech.stop() }
                .accessibilityIdentifier("speech-stop-button")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: 780)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func playerButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(CatecismoTheme.accent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(label))
    }

    /// Paragraph counter and sleep timer. They stack at accessibility sizes so the buttons keep their room.
    @ViewBuilder private var playerStatus: some View {
        let counter = Text(verbatim: L10n.format("Parágrafo %lld de %lld", locale, max(speech.currentParagraphIndex, 0) + 1, speech.totalParagraphs))
            .font(.caption.weight(.semibold))
            .foregroundStyle(CatecismoTheme.muted)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 2) {
                counter
                sleepTimerIndicator
            }
        } else {
            HStack(spacing: 8) {
                counter
                sleepTimerIndicator
            }
        }
    }

    @ViewBuilder private var sleepTimerIndicator: some View {
        if let deadline = speech.sleepDeadline {
            TimelineView(.everyMinute) { context in
                let minutes = max(1, Int((deadline.timeIntervalSince(context.date) / 60).rounded(.up)))
                sleepIndicator(
                    text: L10n.format("%lld min", locale, minutes),
                    accessibility: L10n.format("Timer de sono: %lld min restantes", locale, minutes)
                )
            }
        } else if speech.isActive, speech.sleepTimer == .endOfChapter {
            let sleepTitle = L10n.string("Timer de sono", locale)
            sleepIndicator(text: nil, accessibility: "\(sleepTitle): \(speech.sleepTimer.title(locale))")
        }
    }

    private func sleepIndicator(text: String?, accessibility: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: "moon.zzz")
            if let text {
                Text(verbatim: text)
            }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(CatecismoTheme.accent)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: accessibility))
        .accessibilityIdentifier("sleep-timer-indicator")
    }

    // MARK: - State

    private func completeCurrentChapter() {
        library.completeChapter(at: selectedChapter, in: guide)
        if selectedChapter + 1 < guide.chapterCount {
            selectedChapter += 1
        } else if library.completion(for: guide) >= 1 {
            showsGuideCompleted = true
        }
        // Skipped when the completion alert is shown, so the two prompts never compete.
        if !showsGuideCompleted, library.streak() >= ReviewPrompt.streakDays {
            ReviewPrompt.requestIfAppropriate(lastVersion: $reviewPromptVersion) { requestReview() }
        }
    }

    private func source(number: Int?) -> String {
        if let number { return "\(L10n.string("Catecismo", locale)) §\(number)" }
        return [guide.title, chapter?.title].compactMap { $0 }.joined(separator: " · ")
    }

    private func paragraphScrollID(_ index: Int) -> String { "paragraph-\(index)" }

    private func restorePositionIfNeeded() {
        guard !didRestore else { return }
        didRestore = true
        let requested = target.flatMap { guide.chapters.indices.contains($0.chapter) ? $0 : nil }
        guard let position = requested ?? library.position(for: guide) else { return }
        // A target that points at a paragraph is highlighted; opening a chapter from the start is not.
        if let requested, requested.paragraph > 0 || guide.isCatechism { highlightedParagraph = requested.paragraph }
        let request = position.paragraph > 0 || requested != nil ? ScrollRequest(paragraph: position.paragraph) : nil
        scrollRequest = request
        if position.chapter != selectedChapter {
            if request == nil { scrollRequest = ScrollRequest(paragraph: nil) }
            selectedChapter = position.chapter
        }
    }

    private func saveReadingState() {
        if let sessionStart {
            library.addReadingTime(Date().timeIntervalSince(sessionStart))
            self.sessionStart = nil
        }
        guard chapter != nil else { return }
        library.savePosition(ReadingPosition(chapter: selectedChapter, paragraph: topVisibleParagraph), for: guide)
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            configuration.title
            configuration.icon.imageScale(.small)
        }
    }
}

private struct ChapterListView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.locale) private var locale
    let guide: Guide
    /// iPad: the half-height sheet would show only a handful of chapters.
    let isWide: Bool
    @Binding var selectedChapter: Int
    let close: () -> Void

    var body: some View {
        let completed = library.completedChapters(for: guide)
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(guide.chapters.indices, id: \.self) { index in
                        Button {
                            selectedChapter = index
                            close()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: completed.contains(index) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(completed.contains(index) ? CatecismoTheme.gold : CatecismoTheme.muted)
                                Text(guide.chapters[index].title)
                                    .font(.system(.body, design: .serif))
                                    .fontWeight(index == selectedChapter ? .bold : .regular)
                                    .foregroundStyle(CatecismoTheme.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .frame(minHeight: 36)
                        }
                        .accessibilityLabel(Text(verbatim: guide.chapters[index].title))
                        .accessibilityAddTraits(index == selectedChapter ? .isSelected : [])
                        .listRowBackground(index == selectedChapter ? CatecismoTheme.highlight : CatecismoTheme.paper)
                        .id(index)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(CatecismoTheme.canvas)
                .task {
                    // The rows do not exist yet while the sheet is still being presented.
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    proxy.scrollTo(selectedChapter, anchor: .center)
                }
            }
            .navigationTitle(L10n.string("Capítulos", locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { close() }
                }
            }
        }
        .presentationDetents(isWide ? [.large] : [.medium, .large])
        .accessibilityIdentifier("chapter-list")
    }
}
