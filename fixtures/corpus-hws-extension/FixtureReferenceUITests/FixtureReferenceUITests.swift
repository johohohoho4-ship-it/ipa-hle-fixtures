import XCTest

/// Corpus smoke test for project19's host app / ExtensionCorpus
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
        XCTAssertTrue(app.staticTexts["Hello World"].waitForExistence(timeout: 10), "Der Hello-World-Text fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "ExtensionCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
