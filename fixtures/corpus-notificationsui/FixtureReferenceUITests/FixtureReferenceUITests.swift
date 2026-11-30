import XCTest

/// Corpus smoke test for NotificationsUICorpus (Apache-2.0, soapyigu/Swift-30-Projects).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "NotificationsUICorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
