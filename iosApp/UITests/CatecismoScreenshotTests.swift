import XCTest

/// Walks through the app in every language and keeps a screenshot of each screen.
@MainActor
final class CatecismoScreenshotTests: XCTestCase {
    private struct LocaleCase {
        let slug: String
        let language: String
        let appleLocale: String
        let tabs: [String: String]
        let homeHeading: String
        let guideTitle: String
        let saveQuote: String

        static let all = [
            LocaleCase(slug: "pt", language: "pt-BR", appleLocale: "pt_BR",
                       tabs: ["home": "Início", "library": "Biblioteca", "prayers": "Orações", "saved": "Minha biblioteca"],
                       homeHeading: "Para hoje", guideTitle: "O dom da fé", saveQuote: "Salvar como citação"),
            LocaleCase(slug: "en", language: "en", appleLocale: "en_US",
                       tabs: ["home": "Home", "library": "Library", "prayers": "Prayers", "saved": "My Library"],
                       homeHeading: "For today", guideTitle: "The Gift of Faith", saveQuote: "Save as quote"),
            LocaleCase(slug: "es", language: "es", appleLocale: "es_ES",
                       tabs: ["home": "Inicio", "library": "Biblioteca", "prayers": "Oraciones", "saved": "Mi biblioteca"],
                       homeHeading: "Para hoy", guideTitle: "El don de la fe", saveQuote: "Guardar como cita"),
            LocaleCase(slug: "fr", language: "fr", appleLocale: "fr_FR",
                       tabs: ["home": "Accueil", "library": "Bibliothèque", "prayers": "Prières", "saved": "Ma bibliothèque"],
                       homeHeading: "Pour aujourd’hui", guideTitle: "Le don de la foi", saveQuote: "Enregistrer comme citation"),
        ]
    }

    private let app = XCUIApplication()

    func testPortuguese() { walkThrough(LocaleCase.all[0]) }
    func testEnglish() { walkThrough(LocaleCase.all[1]) }
    func testSpanish() { walkThrough(LocaleCase.all[2]) }
    func testFrench() { walkThrough(LocaleCase.all[3]) }

    /// The language chosen inside the app must win over the language of the device.
    func testInAppLanguageOverridesDeviceLanguage() {
        let portuguese = LocaleCase.all[0]
        launch(language: portuguese.language, deviceLanguage: "en", deviceLocale: "en_US")
        XCTAssertTrue(app.staticTexts[portuguese.homeHeading].firstMatch.waitForExistence(timeout: 20))
        selectSection("library", portuguese)
        XCTAssertTrue(app.staticTexts[portuguese.guideTitle].firstMatch.waitForExistence(timeout: 10))
        capture("override-pt-on-english-device")
    }

    func testDarkAppearance() {
        let portuguese = LocaleCase.all[0]
        launch(portuguese, appearance: "dark")
        waitForScreen("screen-home")
        capture("dark-home")
        selectSection("library", portuguese)
        waitForScreen("screen-library")
        openGuide("o-dom-da-fe")
        capture("dark-reader")
        launch(portuguese, appearance: "dark")
        selectSection("prayers", portuguese)
        waitForScreen("screen-prayers")
        capture("dark-prayers")
    }

    /// Largest accessibility text size: the main screens must still show their controls, and the rosary button must be reachable.
    func testAccessibilityTextSize() {
        let portuguese = LocaleCase.all[0]
        let largestText = "UICTContentSizeCategoryAccessibilityXXXL"
        launch(portuguese, contentSize: largestText)
        waitForScreen("screen-home")
        require(app.staticTexts[portuguese.homeHeading].firstMatch, "a11y-home")
        capture("a11y-home")

        selectSection("library", portuguese)
        waitForScreen("screen-library")
        capture("a11y-library")
        openGuide("o-dom-da-fe")
        require(app.staticTexts[portuguese.guideTitle].firstMatch, "a11y-reader")
        capture("a11y-reader")

        launch(portuguese, contentSize: largestText)
        selectSection("prayers", portuguese)
        waitForScreen("screen-prayers")
        let rosary = app.buttons["prayers-rosary"].firstMatch
        require(rosary, "a11y-prayers", timeout: 30)
        scrollDown(until: rosary)
        capture("a11y-prayers")
        rosary.tap()
        waitForScreen("screen-rosary")
        let next = app.buttons["rosary-next"].firstMatch
        require(next, "a11y-rosary", timeout: 30)
        // Three steps in is the first Hail Mary, so the bead counter ("Conta 1 de 3") is on screen for the capture.
        for _ in 0..<3 { next.tap() }
        scrollDown(until: next)
        XCTAssertTrue(next.isHittable, "rosary-next must stay reachable at the largest text size")
        capture("a11y-rosary")
    }

    /// Narration, cross references and sharing a passage as a picture.
    func testReaderTools() {
        let portuguese = LocaleCase.all[0]
        launch(portuguese)
        selectSection("library", portuguese)
        let search = app.textFields["library-search-field"]
        require(search, "search-field")
        search.tap()
        search.typeText("27\n")
        let hit = app.buttons.matching(identifier: "search-hit").firstMatch
        require(hit, "search-27")
        capture("tools-01-search-number")
        hit.tap()
        require(app.staticTexts["catechism-paragraph-27"].firstMatch, "paragraph-27")

        let play = app.buttons["speech-play-button"].firstMatch
        scrollUp(until: play)
        play.tap()
        require(app.buttons["speech-stop-button"].firstMatch, "mini-player")
        capture("tools-02-narration")
        app.buttons["speech-stop-button"].firstMatch.tap()

        let reference = app.buttons["reference-355"].firstMatch
        scrollDown(until: reference)
        reference.tap()
        require(app.staticTexts["catechism-paragraph-355"].firstMatch, "paragraph-355")
        capture("tools-03-reference")

        // Paragraphs above the target are also in the tree; pick one that is on screen.
        let actions = app.buttons.matching(identifier: "paragraph-actions").allElementsBoundByIndex
            .first { $0.isHittable && $0.frame.minY > 130 }
        XCTAssertNotNil(actions, "No paragraph menu on screen")
        actions?.tap()
        let share = app.buttons["Compartilhar como imagem"].firstMatch
        require(share, "share-menu")
        capture("tools-04-menu")
        share.tap()
        require(app.buttons["Compartilhar"].firstMatch, "share-sheet")
        XCTAssertTrue(app.buttons["Compartilhar"].firstMatch.isHittable, "The share button must be visible without scrolling")
        capture("tools-05-quote-image")
    }

    private func walkThrough(_ locale: LocaleCase) {
        launch(locale)
        waitForScreen("screen-home")
        XCTAssertTrue(app.staticTexts[locale.homeHeading].firstMatch.waitForExistence(timeout: 10))
        capture("\(locale.slug)-01-home")

        selectSection("library", locale)
        waitForScreen("screen-library")
        capture("\(locale.slug)-02-library")

        openGuide("o-dom-da-fe")
        XCTAssertTrue(app.staticTexts[locale.guideTitle].firstMatch.waitForExistence(timeout: 5))
        capture("\(locale.slug)-03-reader")
        app.buttons["guide-favorite-button"].firstMatch.tap()
        let actions = app.buttons.matching(identifier: "paragraph-actions").firstMatch
        scrollDown(until: actions)
        actions.tap()
        let save = app.buttons[locale.saveQuote].firstMatch
        // The quote may already exist from an earlier run on this simulator.
        if save.waitForExistence(timeout: 3) { save.tap() } else { app.tap() }
        let complete = app.buttons["complete-chapter-button"]
        scrollDown(until: complete)
        capture("\(locale.slug)-04-reflection")
        complete.tap()

        launch(locale)
        selectSection("library", locale)
        let search = app.textFields["library-search-field"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("2217")
        let hit = app.buttons.matching(identifier: "search-hit").firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10))
        capture("\(locale.slug)-05-search")
        hit.tap()
        let paragraph = app.staticTexts["catechism-paragraph-2217"].firstMatch
        XCTAssertTrue(paragraph.waitForExistence(timeout: 10))
        capture("\(locale.slug)-06-catechism")
        let chapterList = app.buttons["chapter-picker-button"].firstMatch
        scrollUp(until: chapterList)
        chapterList.tap()
        require(app.buttons["O quarto mandamento"].firstMatch, "chapter-list")
        capture("\(locale.slug)-07-chapters")

        launch(locale)
        selectSection("prayers", locale)
        waitForScreen("screen-prayers")
        capture("\(locale.slug)-08-prayers")
        app.buttons["prayers-rosary"].firstMatch.tap()
        let next = app.buttons["rosary-next"].firstMatch
        require(next, "rosary")
        for _ in 0..<9 { next.tap() }
        capture("\(locale.slug)-09-rosary")

        launch(locale)
        selectSection("saved", locale)
        waitForScreen("screen-saved")
        capture("\(locale.slug)-10-my-library")
        app.buttons["settings-button"].firstMatch.tap()
        XCTAssertTrue(app.buttons["settings-close"].firstMatch.waitForExistence(timeout: 5))
        capture("\(locale.slug)-11-settings")
    }

    private func launch(_ locale: LocaleCase, appearance: String = "light", contentSize: String? = nil) {
        launch(language: locale.language, deviceLanguage: locale.language, deviceLocale: locale.appleLocale, appearance: appearance, contentSize: contentSize)
    }

    private func launch(language: String, deviceLanguage: String, deviceLocale: String, appearance: String = "light", contentSize: String? = nil) {
        continueAfterFailure = false
        app.terminate()
        app.launchArguments = [
            "-catecismo.language", language,
            "-catecismo.appearance", appearance,
            "-catecismo.rosary", "",
            "-catecismo.disableReviewPrompt", "YES",
            "-AppleLanguages", "(\(deviceLanguage))",
            "-AppleLocale", deviceLocale,
        ]
        if let contentSize = contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
    }

    /// Keeps a screenshot and the element tree when something expected is missing.
    private func require(_ element: XCUIElement, _ name: String, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        if element.waitForExistence(timeout: timeout) { return }
        capture("failure-\(name)")
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "failure-\(name)-tree"
        tree.lifetime = .keepAlways
        add(tree)
        XCTFail("Missing element: \(name)", file: file, line: line)
    }

    private func openGuide(_ id: String) {
        let card = app.buttons["guide-card-\(id)"].firstMatch
        // The cards come from a lazy grid that can fill in late on a busy simulator. At the largest text sizes the
        // card may sit several screens down and is only created once scrolled near, so scrolling also brings it into existence.
        _ = card.waitForExistence(timeout: 15)
        scrollDown(until: card)
        XCTAssertTrue(card.exists, "Missing guide card: \(id)")
        card.tap()
        waitForScreen("screen-reader")
    }

    /// iPhone shows a tab bar; iPad shows a sidebar.
    private func selectSection(_ section: String, _ locale: LocaleCase) {
        let tab = app.tabBars.buttons[locale.tabs[section]!].firstMatch
        if tab.waitForExistence(timeout: 5) {
            tab.tap()
            return
        }
        let row = app.descendants(matching: .any).matching(identifier: "section-\(section)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Missing section: \(section)")
        row.tap()
    }

    private func waitForScreen(_ identifier: String) {
        let screen = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(screen.waitForExistence(timeout: 20), "Missing screen: \(identifier)")
    }

    private func scrollDown(until element: XCUIElement) {
        for _ in 0..<24 {
            if element.exists && element.isHittable { return }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.75))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.45))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(element.isHittable, "Could not scroll to \(element)")
    }

    private func scrollUp(until element: XCUIElement) {
        for _ in 0..<24 {
            // Elements under the translucent navigation bar report as hittable but swallow the tap.
            if element.exists && element.isHittable && element.frame.minY > 130 { return }
            app.swipeDown()
        }
        XCTAssertTrue(element.isHittable, "Could not scroll back to \(element)")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
