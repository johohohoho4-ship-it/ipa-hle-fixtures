import XCTest

/// Corpus smoke test for NamesToFacesCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Der "+"-Knopf (systemItem .add) und die Collection View stammen aus
        // dem Startbildschirm. Der Knopf wird bewusst NICHT angetippt:
        // UIImagePickerController und Fotoauswahl bleiben im Test geschlossen.
        XCTAssertTrue(app.collectionViews.firstMatch.waitForExistence(timeout: 10),
                      "Die Collection View des Startbildschirms fehlt")
        // Der System-Add-Knopf ist je nach Simulator-Sprache unterschiedlich
        // benannt; die Navigationsleiste hat hier genau einen Knopf.
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 10),
                      "Der Add-Knopf der Navigationsleiste fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "NamesToFacesCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
