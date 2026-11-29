import XCTest

/// Corpus smoke test for WeSplit (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["WeSplit"].waitForExistence(timeout: 10), "Der Startbildschirm zeigt den Titel WeSplit nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "WeSplit-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
