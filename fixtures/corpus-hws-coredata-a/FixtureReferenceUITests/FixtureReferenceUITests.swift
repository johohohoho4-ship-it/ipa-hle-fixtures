import XCTest

/// Corpus smoke test for Project 12a (NSCoding) (Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        XCTAssertTrue(app.buttons["Add"].waitForExistence(timeout: 10), "Der Hinzufügen-Button fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "CoreDataACorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
