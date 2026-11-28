import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testAlignmentGuidesReportEveryFrame() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["guides.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The alignment guides fixture must appear")
        expectation(for: NSPredicate(format: "label == %@", "SWA_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-alignment-guides-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
