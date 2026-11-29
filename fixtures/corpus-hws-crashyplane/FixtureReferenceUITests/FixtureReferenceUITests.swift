import XCTest

/// Corpus smoke test for CrashyPlaneCorpus (project36 / UIKit/SpriteKit/Spiel, Unlicense, twostraws/HackingWithSwift).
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
        start.name = "CrashyPlaneCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
