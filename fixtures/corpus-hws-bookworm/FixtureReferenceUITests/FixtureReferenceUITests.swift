import XCTest

/// Corpus smoke test for Bookworm (Unlicense, twostraws/HackingWithSwift).
/// It checks the cold start of the empty book list and records the first screen.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.navigationBars["Bookworm"].waitForExistence(timeout: 10), "Der Startbildschirm fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "Bookworm-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
