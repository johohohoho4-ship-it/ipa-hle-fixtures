import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "corpus-cold-start"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
