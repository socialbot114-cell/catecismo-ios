import SwiftUI

/// The paragraph a note belongs to, with the note being edited when there already is one.
struct NoteTarget: Identifiable {
    let guideID: String
    let chapter: Int
    let paragraph: Int
    /// The paragraph as the reader shows it, without the Catechism number.
    let paragraphText: String
    let note: ParagraphNote?

    var id: String { ParagraphNote.key(guideID: guideID, chapter: chapter, paragraph: paragraph) }
}

/// Writes, edits or deletes the private note on one paragraph.
struct NoteEditorView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @FocusState private var isFocused: Bool
    @State private var draft: String
    @State private var showsDeleteConfirmation = false

    let target: NoteTarget

    private static let excerptLength = 200

    init(target: NoteTarget) {
        self.target = target
        _draft = State(initialValue: target.note?.text ?? "")
    }

    private var excerpt: String {
        let text = target.paragraphText
        return text.count > Self.excerptLength ? String(text.prefix(Self.excerptLength)) + "…" : text
    }

    var body: some View {
        NavigationStack {
            ScreenScroll(spacing: 16) {
                Text(verbatim: excerpt)
                    .font(.system(.subheadline, design: .serif))
                    .foregroundStyle(CatecismoTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 12) {
                    TextEditor(text: $draft)
                        .font(.body)
                        .foregroundStyle(CatecismoTheme.ink)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 180)
                        .focused($isFocused)
                        .onChange(of: draft) { _, newValue in
                            if newValue.count > ParagraphNote.maxLength {
                                draft = String(newValue.prefix(ParagraphNote.maxLength))
                            }
                        }
                        .accessibilityLabel(Text("Nota do parágrafo"))
                        .accessibilityIdentifier("note-editor-text")

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Salvo somente neste aparelho")
                        Spacer(minLength: 8)
                        Text(verbatim: L10n.format("%lld de %lld", locale, draft.count, ParagraphNote.maxLength))
                            .monospacedDigit()
                            .accessibilityIdentifier("note-counter")
                    }
                    .font(.footnote)
                    .foregroundStyle(CatecismoTheme.muted)

                    Text("Uma nota vazia é removida ao salvar.")
                        .font(.footnote)
                        .foregroundStyle(CatecismoTheme.muted)
                }
                .card()

                if target.note != nil {
                    Button(role: .destructive) { showsDeleteConfirmation = true } label: {
                        Label("Excluir nota", systemImage: "trash")
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("note-delete-button")
                }
            }
            .accessibilityIdentifier("note-editor")
            .navigationTitle(L10n.string("Nota do parágrafo", locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .accessibilityIdentifier("note-save-button")
                }
            }
            .confirmationDialog(
                L10n.string("Excluir esta nota?", locale),
                isPresented: $showsDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Excluir nota", role: .destructive) { delete() }
                Button("Cancelar", role: .cancel) {}
            }
            .onAppear { isFocused = true }
        }
    }

    private func save() {
        library.setNote(draft, guideID: target.guideID, chapter: target.chapter, paragraph: target.paragraph)
        dismiss()
    }

    private func delete() {
        if let note = target.note { library.removeNote(note) }
        dismiss()
    }
}

/// The note shown under its paragraph in the reader. Tapping it opens the editor.
struct InlineParagraphNote: View {
    let note: ParagraphNote
    let edit: () -> Void

    var body: some View {
        Button(action: edit) {
            Label {
                Text(verbatim: note.text)
                    .font(.footnote)
                    .foregroundStyle(CatecismoTheme.muted)
                    .multilineTextAlignment(.leading)
                    .lineLimit(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } icon: {
                Image(systemName: "note.text")
                    .foregroundStyle(CatecismoTheme.goldText)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Editar nota"))
        .accessibilityIdentifier("paragraph-note")
    }
}
