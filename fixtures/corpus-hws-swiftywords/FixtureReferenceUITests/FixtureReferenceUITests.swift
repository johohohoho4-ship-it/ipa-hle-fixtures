import XCTest

/// Corpus smoke test for SwiftyWordsCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // "Clues" ist der statische Überschriftstext aus Main.storyboard;
        // die Buchstaben-Buttons und Leveltexte werden lokal geladen.
        XCTAssertTrue(app.staticTexts["Clues"].waitForExistence(timeout: 10),
                      "Die Clues-Überschrift des Startbildschirms fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SwiftyWordsCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
