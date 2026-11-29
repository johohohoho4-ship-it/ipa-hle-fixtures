import XCTest

/// Corpus smoke test for MultibrowserCorpus (project31 / UIKit/UICollectionView/WKWebView, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["Multibrowser"].waitForExistence(timeout: 10),
                      "Navigationstitel 'Multibrowser' fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "MultibrowserCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
