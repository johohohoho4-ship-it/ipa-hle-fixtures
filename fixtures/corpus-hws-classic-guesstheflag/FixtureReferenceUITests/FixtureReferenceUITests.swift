import XCTest

/// Corpus smoke test for ClassicGuessTheFlagCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.buttons.element(boundBy: 0).waitForExistence(timeout: 10),
                      "Keine Länderknöpfe sichtbar")
        XCTAssertEqual(app.buttons.count, 3,
                       "Es sollten genau drei Länderknöpfe sichtbar sein")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "ClassicGuessTheFlagCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
