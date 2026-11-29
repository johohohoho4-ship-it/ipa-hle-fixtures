import XCTest

/// Corpus smoke test for Project15 / UIKitAnimationCorpus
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
        XCTAssertTrue(app.buttons["Tap"].waitForExistence(timeout: 10), "Der Tap-Button fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "UIKitAnimationCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
