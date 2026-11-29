import XCTest

/// Corpus smoke test for Instafilter (Unlicense, twostraws/HackingWithSwift).
/// It checks the cold start without a selected photo and records the first screen.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["No picture"].waitForExistence(timeout: 10), "Der Startbildschirm fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "Instafilter-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
