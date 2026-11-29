import XCTest

/// Corpus smoke test for StormViewerCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["Storm Viewer"].waitForExistence(timeout: 10),
                      "Der Startbildschirm zeigt den Titel Storm Viewer nicht")
        XCTAssertTrue(app.tables.cells.element(boundBy: 0).waitForExistence(timeout: 10),
                      "Die Bilderliste ist leer")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "StormViewerCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
