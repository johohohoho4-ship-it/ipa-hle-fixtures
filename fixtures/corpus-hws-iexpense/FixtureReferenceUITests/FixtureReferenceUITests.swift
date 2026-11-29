import XCTest

/// Corpus smoke test for iExpense (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["iExpense"].waitForExistence(timeout: 10), "Der Startbildschirm zeigt den Titel iExpense nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "iExpense-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
