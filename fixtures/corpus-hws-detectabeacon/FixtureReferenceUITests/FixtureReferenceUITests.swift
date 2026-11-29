import XCTest

/// Corpus smoke test for Detect-a-Beacon (Project 22, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        // Das Storyboard zeigt "UNKNOWN", bis ein Beacon gefunden wird. Der
        // Test tippt nichts an und erteilt keine Standortberechtigung.
        XCTAssertTrue(app.staticTexts["UNKNOWN"].waitForExistence(timeout: 10),
                      "Distanzlabel 'UNKNOWN' fehlt")

        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "DetectABeaconCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
