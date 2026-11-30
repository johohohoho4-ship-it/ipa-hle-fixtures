import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testEffectsReportFramesAndEditableNavigationTitle() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["effects.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The effects fixture must appear")
        expectation(for: NSPredicate(format: "label == %@", "SFE_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let initialBar = app.navigationBars["Initial"]
        XCTAssertTrue(initialBar.waitForExistence(timeout: 5),
                      "navigationTitle(_: Binding<String>) must show the initial value")

        let rename = app.buttons["effects.rename"]
        XCTAssertTrue(rename.waitForExistence(timeout: 5))
        rename.tap()

        let changedBar = app.navigationBars["Changed"]
        XCTAssertTrue(changedBar.waitForExistence(timeout: 5),
                      "Changing the binding must update the navigation title")

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-effects-aspect-scale-visualeffect-navtitle"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
