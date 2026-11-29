import XCTest

/// Corpus smoke test for Selfie Share (Project 25, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.navigationBars["Selfie Share"].waitForExistence(timeout: 10),
                      "Navigationstitel 'Selfie Share' fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SelfieShareCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
