import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testSwiftObjectLifecycleCompletes() {
        let app = XCUIApplication()
        app.launch()

        let title = app.staticTexts["e2.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 20), "The ARC fixture must appear")
        XCTAssertEqual(title.label, "Swift ARC")

        let status = app.staticTexts["e2.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        expectation(for: NSPredicate(format: "label == %@", "E2_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swift-arc-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
