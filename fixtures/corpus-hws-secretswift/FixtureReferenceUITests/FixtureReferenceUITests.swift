import XCTest

/// Corpus smoke test for SecretSwiftCorpus (project28 / UIKit/Keychain/Authentication, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["Nothing to see here"].waitForExistence(timeout: 10),
                      "Navigationstitel 'Nothing to see here' fehlt")
        XCTAssertTrue(app.buttons["Authenticate"].exists, "Authenticate-Button fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SecretSwiftCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
