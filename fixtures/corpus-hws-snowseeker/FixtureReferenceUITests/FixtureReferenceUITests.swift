import XCTest

/// Corpus smoke test for SnowSeeker (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.navigationBars["Resorts"].waitForExistence(timeout: 10),
                      "Der Ferienort-Katalog (Navigationstitel „Resorts“) fehlt")
        XCTAssertTrue(app.staticTexts["Les Trois Vallées"].waitForExistence(timeout: 10),
                      "Der aus resorts.json dekodierte erste Ferienort fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SnowSeekerCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
