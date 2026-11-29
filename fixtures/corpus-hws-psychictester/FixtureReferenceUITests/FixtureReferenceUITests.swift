import XCTest

/// Corpus smoke test for PsychicTesterCorpus (Project37 / UIKit/Core Motion/Animation, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        XCTAssertTrue(app.alerts["Adjust your settings"].waitForExistence(timeout: 15),
                      "Hinweisdialog 'Adjust your settings' fehlt")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "PsychicTesterCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
