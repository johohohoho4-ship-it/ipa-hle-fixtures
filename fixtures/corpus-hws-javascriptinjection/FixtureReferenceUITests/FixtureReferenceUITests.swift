import XCTest

/// Corpus smoke test for Project16 / JavaScriptInjectionCorpus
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
        XCTAssertTrue(app.maps.firstMatch.waitForExistence(timeout: 10), "Die Karte fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "JavaScriptInjectionCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
