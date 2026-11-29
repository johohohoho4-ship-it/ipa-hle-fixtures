import XCTest

/// Corpus smoke test for SwiftStringsCorpus (project32 / UIKit/Text/Attributed String, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.tables.cells.element(boundBy: 0).waitForExistence(timeout: 10),
                      "Projektliste ist leer")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SwiftStringsCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
