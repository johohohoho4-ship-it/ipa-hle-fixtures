import XCTest

/// Corpus smoke test for AutoLayoutCodeCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Die fünf Labels werden in viewDidLoad programmatisch angelegt.
        XCTAssertTrue(app.staticTexts["AWESOME"].waitForExistence(timeout: 10),
                      "Das programmatisch gesetzte Label AWESOME fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "AutoLayoutCodeCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
