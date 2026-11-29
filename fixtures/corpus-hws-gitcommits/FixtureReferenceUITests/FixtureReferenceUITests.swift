import XCTest

/// Corpus smoke test for GitCommitsCorpus (Project38 / UIKit/UITableView/JSON/Netzwerk, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10),
                      "Navigation Controller fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "GitCommitsCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
