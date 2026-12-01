import XCTest

final class FixtureReferenceUITests: XCTestCase {
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testEffectPixelsAndAlignmentGuideBoundaries() {
        let app = XCUIApplication()
        app.launch()
        let toggle = app.buttons["h3r.switch"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 20))
        capture("h3-effects")
        toggle.tap()
        expectation(for: NSPredicate(format: "label == %@", "Show effects"), evaluatedWith: toggle)
        waitForExpectations(timeout: 10)
        capture("h3-guide-boundaries")
        let vertical = app.buttons["h3r.vertical"]
        XCTAssertTrue(vertical.waitForExistence(timeout: 10))
        vertical.tap()
        expectation(for: NSPredicate(format: "label == %@", "Show horizontal guides"), evaluatedWith: vertical)
        waitForExpectations(timeout: 10)
        capture("h3-vertical-guides")
    }
}
