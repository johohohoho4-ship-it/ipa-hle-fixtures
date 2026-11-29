import XCTest

/// Corpus smoke test for ViewsAndModifiers (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.staticTexts["First"].waitForExistence(timeout: 10),
                      "Die Kapsel-Beschriftung aus dem Modifier-Beispiel fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "ViewsAndModifiersCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
