import XCTest

/// Corpus smoke test for SwiftDataProject (Unlicense, twostraws/HackingWithSwift).
/// It measures the cold start of a SwiftData NavigationStack: the "Users" list
/// with its SwiftData toolbar (sample users and sort menu).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["Users"].waitForExistence(timeout: 10),
                      "Der Startbildschirm „Users“ erschien nicht")
        XCTAssertTrue(app.buttons["Add Samples 1"].firstMatch.waitForExistence(timeout: 10),
                      "Die SwiftData-Toolbar fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SwiftDataProject-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
