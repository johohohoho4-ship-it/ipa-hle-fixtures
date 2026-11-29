import XCTest

/// Corpus smoke test for EasyBrowserCorpus (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Der Webinhalt hängt vom Netzwerk ab; der Open-Knopf ist lokal und stabil.
        XCTAssertTrue(app.buttons["Open"].waitForExistence(timeout: 10),
                      "Der Open-Knopf in der Navigationsleiste fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "EasyBrowserCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
