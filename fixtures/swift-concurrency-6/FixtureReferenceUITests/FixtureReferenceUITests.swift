import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testThrowingChildrenOfADiscardingGroup() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["concurrency6.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20))
        expectation(for: NSPredicate(format: "label == %@", "CC6_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swift-concurrency-6-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
