import XCTest

/// Corpus smoke test for Instafilter (Core Image) (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.buttons["Change Filter"].waitForExistence(timeout: 10), "Der Filter-Button fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "InstafilterUIKitCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
