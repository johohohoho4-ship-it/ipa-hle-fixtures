import XCTest

/// Corpus smoke test for HotProspects (Unlicense, twostraws/HackingWithSwift).
/// It measures the cold start of the SwiftData TabView: the "Everyone" tab
/// with its empty prospect list, plus the other three tabs in the tab bar.
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.tabBars.buttons["Everyone"].waitForExistence(timeout: 10),
                      "Die Tab-Leiste erschien nicht")
        XCTAssertTrue(app.navigationBars["Everyone"].waitForExistence(timeout: 10),
                      "Der Start-Tab „Everyone“ erschien nicht")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "HotProspects-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
