import XCTest

/// Corpus smoke test for Bucketlist (Unlicense, twostraws/HackingWithSwift).
/// It measures the cold start of the locked map screen: the app asks for
/// biometrics only on tap, so the first screen is the "Unlock Places" button.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.buttons["Unlock Places"].waitForExistence(timeout: 10),
                      "Der Sperrbildschirm mit „Unlock Places“ erschien nicht")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "Bucketlist-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
