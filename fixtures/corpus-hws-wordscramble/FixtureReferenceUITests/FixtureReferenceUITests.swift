import XCTest

/// Corpus smoke test for WordScramble (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.textFields["Enter your word"].waitForExistence(timeout: 10), "Der Startbildschirm zeigt das Eingabefeld nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "WordScramble-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
