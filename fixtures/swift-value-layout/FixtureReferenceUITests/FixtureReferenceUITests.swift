import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testGenericStructWithThinFunctionField() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["value-layout.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20))
        expectation(for: NSPredicate(format: "label == %@", "VALUE_LAYOUT_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swift-value-layout-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
