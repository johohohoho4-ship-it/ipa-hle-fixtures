import XCTest

/// Corpus smoke test for Pachinko (SpriteKit physics) (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 10), "Kein App-Fenster sichtbar")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "PachinkoCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
