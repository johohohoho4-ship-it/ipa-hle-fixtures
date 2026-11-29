import XCTest

/// Corpus smoke test for Flashzilla (Unlicense, twostraws/HackingWithSwift).
/// It measures the cold start of the card screen: the running countdown label
/// above the (initially empty) card stack and the add button.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        let timeLabel = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Time:'")
        ).firstMatch
        XCTAssertTrue(timeLabel.waitForExistence(timeout: 10),
                      "Der Countdown „Time:“ erschien nicht")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "Flashzilla-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
