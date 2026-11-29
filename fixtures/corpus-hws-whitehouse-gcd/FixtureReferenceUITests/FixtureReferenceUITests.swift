import XCTest

/// Corpus smoke test for the GCD variant of Whitehouse Petitions (Unlicense).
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
        start.name = "WhitehouseGCDCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
