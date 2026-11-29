import XCTest

/// Corpus smoke test for Local Notifications (Project 21, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.navigationBars.buttons["Schedule"].waitForExistence(timeout: 10),
                      "Navigationstitel/Button 'Schedule' fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "LocalNotificationsCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
