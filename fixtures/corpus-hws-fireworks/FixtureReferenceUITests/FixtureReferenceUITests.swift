import XCTest

/// Corpus smoke test for Project20 / FireworksCorpus
/// (Unlicense, twostraws/HackingWithSwift).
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
        start.name = "FireworksCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
