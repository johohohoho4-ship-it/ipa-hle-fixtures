import XCTest

/// Corpus smoke test for WhitehouseCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Die Tab-Bar stammt aus Main.storyboard; die Tabellenzeilen hängen
        // dagegen vom (toten) Whitehouse-Endpunkt ab und werden nicht geprüft.
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10),
                      "Die Tab-Bar des Startbildschirms fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "WhitehouseCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
