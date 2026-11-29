import XCTest

/// Corpus smoke test for FourInARowCorpus (project34 / UIKit/GameplayKit/Spiel, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["Red's Turn"].waitForExistence(timeout: 10),
                      "Navigationstitel 'Red's Turn' fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "FourInARowCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
