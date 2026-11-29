import XCTest

/// Corpus smoke test for Swifty Ninja (Project 23, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // SpriteKit liefert keine Accessibility-Elemente; die Bewertung stützt
        // sich auf den Screenshot des Startbildes.
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SwiftyNinjaCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
