import XCTest

/// Corpus smoke test for Drawing (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["Inner radius: 125"].waitForExistence(timeout: 10),
                      "Die Spirograph-Bedienleiste fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "DrawingCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
