import XCTest

final class FixtureReferenceUITests: XCTestCase {
    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testAnimationCurvesAndOpacityTransition() {
        let app = XCUIApplication()
        app.launch()
        let status = app.staticTexts["h8.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        capture("H8-start", in: app)
        for kind in ["explicit", "implicit", "transition"] {
            app.buttons["h8.\(kind)"].tap()
            Thread.sleep(forTimeInterval: 1.1)
            capture("H8-\(kind)-during", in: app)
            Thread.sleep(forTimeInterval: 1.7)
            capture("H8-\(kind)-after", in: app)
        }
        XCTAssertEqual(status.label, "done")
    }
}
