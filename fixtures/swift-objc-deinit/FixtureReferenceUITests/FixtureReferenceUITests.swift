import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testMixedHierarchyDeinitCompletes() {
        let app = XCUIApplication()
        app.launch()

        let title = app.staticTexts["e5.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 20), "The deinit fixture must appear")
        XCTAssertEqual(title.label, "Swift/ObjC deinit")

        let status = app.staticTexts["e5.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        expectation(for: NSPredicate(format: "label == %@", "E5_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swift-objc-deinit-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
