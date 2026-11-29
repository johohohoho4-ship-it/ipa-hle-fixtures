import XCTest

/// Corpus smoke test for Marble Maze (Project 26, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // SpriteKit liefert keine Accessibility-Elemente; die Bewertung stützt
        // sich auf den Screenshot des Startbildes. Der Test bewegt nichts und
        // fragt keine Berechtigungen an.
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "MarbleMazeCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
