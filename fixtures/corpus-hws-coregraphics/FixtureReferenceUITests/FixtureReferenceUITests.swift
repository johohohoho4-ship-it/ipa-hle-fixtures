import XCTest

/// Corpus smoke test for Core Graphics (Project 27, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.buttons["Redraw"].waitForExistence(timeout: 10),
                      "Button 'Redraw' fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "CoreGraphicsCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
