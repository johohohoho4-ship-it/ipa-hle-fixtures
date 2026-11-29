import XCTest

/// Corpus smoke test for BetterRest (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["When do you want to wake up?"].waitForExistence(timeout: 10), "Der Startbildschirm zeigt das Weckzeit-Formular nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "BetterRest-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
