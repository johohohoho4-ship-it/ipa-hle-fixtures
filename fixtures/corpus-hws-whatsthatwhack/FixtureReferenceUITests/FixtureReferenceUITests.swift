import XCTest

/// Corpus smoke test for WhatsThatWhackCorpus (project33 / UIKit/SpriteKit/Spiel, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.navigationBars["What's that Whistle?"].waitForExistence(timeout: 10),
                      "Navigationstitel 'What's that Whistle?' fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "WhatsThatWhackCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
