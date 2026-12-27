import XCTest
@testable import Catecismo

final class ParagraphNotesTests: XCTestCase {
    private let guideID = "catecismo-parte-1"

    // MARK: - Saving and reading

    func testNoteIsStoredOnlyOnItsParagraph() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("Lembrar da oração", guideID: guideID, chapter: 2, paragraph: 4)

        XCTAssertEqual(library.note(guideID: guideID, chapter: 2, paragraph: 4)?.text, "Lembrar da oração")
        XCTAssertEqual(library.note(guideID: guideID, chapter: 2, paragraph: 4)?.id, "catecismo-parte-1#2#4")
        XCTAssertNil(library.note(guideID: guideID, chapter: 2, paragraph: 5))
        XCTAssertNil(library.note(guideID: guideID, chapter: 1, paragraph: 4))
        XCTAssertNil(library.note(guideID: "outro-guia", chapter: 2, paragraph: 4))
    }

    func testSurroundingWhitespaceIsTrimmed() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("  \n Primeira linha\nSegunda \t ", guideID: guideID, chapter: 0, paragraph: 0)

        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 0)?.text, "Primeira linha\nSegunda")
    }

    func testBlankTextRemovesTheNote() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("Algo", guideID: guideID, chapter: 0, paragraph: 1)
        library.setNote(" \n\t ", guideID: guideID, chapter: 0, paragraph: 1)

        XCTAssertNil(library.note(guideID: guideID, chapter: 0, paragraph: 1))
        XCTAssertTrue(library.notes.isEmpty)
    }

    func testBlankTextOnAParagraphWithoutNoteChangesNothing() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("   ", guideID: guideID, chapter: 0, paragraph: 0)

        XCTAssertTrue(library.notes.isEmpty)
    }

    func testTextIsCutToTheMaximumLength() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        XCTAssertEqual(ParagraphNote.maxLength, 2000)
        library.setNote(String(repeating: "a", count: 2500), guideID: guideID, chapter: 0, paragraph: 0)

        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 0)?.text.count, 2000)
    }

    func testCutTextDoesNotEndWithSpace() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        // The 2000th character is a space, so the saved text must stop before it.
        library.setNote(String(repeating: "a", count: 1999) + " bbb", guideID: guideID, chapter: 0, paragraph: 0)

        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 0)?.text, String(repeating: "a", count: 1999))
    }

    func testSavingTheSameTextKeepsItsDate() throws {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("Igual", guideID: guideID, chapter: 0, paragraph: 0, on: Date(timeIntervalSince1970: 1_000))
        library.setNote("  Igual ", guideID: guideID, chapter: 0, paragraph: 0, on: Date(timeIntervalSince1970: 2_000))

        let saved = try XCTUnwrap(library.note(guideID: guideID, chapter: 0, paragraph: 0))
        XCTAssertEqual(saved.updatedAt, Date(timeIntervalSince1970: 1_000))
    }

    // MARK: - Removing

    func testRemoveNoteKeepsTheOthers() throws {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("A", guideID: guideID, chapter: 0, paragraph: 0)
        library.setNote("B", guideID: guideID, chapter: 0, paragraph: 1)

        let first = try XCTUnwrap(library.note(guideID: guideID, chapter: 0, paragraph: 0))
        library.removeNote(first)

        XCTAssertNil(library.note(guideID: guideID, chapter: 0, paragraph: 0))
        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 1)?.text, "B")
    }

    // MARK: - Persistence

    func testNotesPersistAcrossLaunches() {
        let defaults = freshDefaults(#function)
        LibraryViewModel(defaults: defaults).setNote("Guardada", guideID: guideID, chapter: 1, paragraph: 3)

        let reopened = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(reopened.notes.count, 1)
        XCTAssertEqual(reopened.note(guideID: guideID, chapter: 1, paragraph: 3)?.text, "Guardada")
    }

    func testOneCorruptNoteKeepsTheOthers() {
        let defaults = freshDefaults(#function)
        defaults.set(
            Data(##"{"catecismo-parte-1#0#0":{"guideID":"catecismo-parte-1","chapter":0,"paragraph":0,"text":"Primeira","updatedAt":700000000},"catecismo-parte-1#0#1":"quebrado","catecismo-parte-1#0#2":{"guideID":"catecismo-parte-1","chapter":0},"catecismo-parte-1#0#3":{"guideID":"catecismo-parte-1","chapter":0,"paragraph":3,"text":"Terceira","updatedAt":700000100}}"##.utf8),
            forKey: "catecismo.notes"
        )

        let library = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(library.notes.keys.sorted(), ["catecismo-parte-1#0#0", "catecismo-parte-1#0#3"])
        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 0)?.text, "Primeira")
        XCTAssertEqual(library.note(guideID: guideID, chapter: 0, paragraph: 3)?.text, "Terceira")

        // Saving again must not write back an empty list in place of the valid notes.
        library.setNote("Nova", guideID: guideID, chapter: 2, paragraph: 0)
        let reopened = LibraryViewModel(defaults: defaults)
        XCTAssertEqual(reopened.notes.keys.sorted(), ["catecismo-parte-1#0#0", "catecismo-parte-1#0#3", "catecismo-parte-1#2#0"])
    }

    // MARK: - Ordering

    func testNotesAreListedNewestFirst() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("meio", guideID: guideID, chapter: 0, paragraph: 1, on: Date(timeIntervalSince1970: 1_500))
        library.setNote("antiga", guideID: guideID, chapter: 0, paragraph: 0, on: Date(timeIntervalSince1970: 1_000))
        library.setNote("nova", guideID: guideID, chapter: 0, paragraph: 2, on: Date(timeIntervalSince1970: 2_000))

        XCTAssertEqual(library.sortedNotes.map(\.text), ["nova", "meio", "antiga"])
    }

    func testEditingAnOldNoteMovesItToTheTop() {
        let library = LibraryViewModel(defaults: freshDefaults(#function))
        library.setNote("antiga", guideID: guideID, chapter: 0, paragraph: 0, on: Date(timeIntervalSince1970: 1_000))
        library.setNote("recente", guideID: guideID, chapter: 0, paragraph: 1, on: Date(timeIntervalSince1970: 2_000))
        library.setNote("antiga editada", guideID: guideID, chapter: 0, paragraph: 0, on: Date(timeIntervalSince1970: 3_000))

        XCTAssertEqual(library.sortedNotes.map(\.text), ["antiga editada", "recente"])
    }

    // MARK: - Helpers

    private func freshDefaults(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
