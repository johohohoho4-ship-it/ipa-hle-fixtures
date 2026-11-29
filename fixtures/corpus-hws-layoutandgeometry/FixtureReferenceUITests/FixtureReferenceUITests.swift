import XCTest

/// Corpus smoke test for LayoutAndGeometry (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["Number 1"].waitForExistence(timeout: 10),
                      "Die erste Karte der horizontalen Scroll-Ansicht fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "LayoutAndGeometryCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
