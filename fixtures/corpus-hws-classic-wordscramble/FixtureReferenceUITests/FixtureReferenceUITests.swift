import XCTest

/// Corpus smoke test for ClassicWordScrambleCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Der Titel ist ein zufälliges Wort aus start.txt, deshalb nur die Struktur prüfen.
        XCTAssertTrue(app.navigationBars.element(boundBy: 0).waitForExistence(timeout: 10),
                      "Keine Navigationsleiste sichtbar")
        XCTAssertTrue(app.tables.firstMatch.waitForExistence(timeout: 10),
                      "Die Wörtertabelle fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "ClassicWordScrambleCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
