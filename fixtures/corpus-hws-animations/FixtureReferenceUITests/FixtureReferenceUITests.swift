import XCTest

/// Corpus smoke test for Animations (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.buttons["Tap Me"].waitForExistence(timeout: 10), "Der Startbildschirm zeigt den Animations-Button nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "Animations-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
