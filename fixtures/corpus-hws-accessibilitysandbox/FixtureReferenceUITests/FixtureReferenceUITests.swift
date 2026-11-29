import XCTest

/// Corpus smoke test for AccessibilitySandbox (Unlicense, twostraws/HackingWithSwift).
/// It measures the cold start of the accessibility demo screen: a single
/// button whose accessibility input labels are set.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.buttons["John Fitzgerald Kennedy"].waitForExistence(timeout: 10),
                      "Der Accessibility-Button erschien nicht")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "AccessibilitySandbox-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
