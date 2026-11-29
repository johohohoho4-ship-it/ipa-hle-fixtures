import XCTest

/// Corpus smoke test for AutoLayoutCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Der Navigationstitel ist ein zufälliger Ländername; die drei
        // Flaggen-Buttons stammen aus dem Storyboard und sind stabil.
        XCTAssertGreaterThanOrEqual(app.buttons.count, 3, "Die drei Flaggen-Buttons fehlen")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "AutoLayoutCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
