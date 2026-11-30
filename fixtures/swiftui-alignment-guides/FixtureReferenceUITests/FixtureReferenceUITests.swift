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

        // The presented sheet: nine nested one-child ZStacks and their guide closure count.
        let show = app.buttons["guides.sheet"]
        XCTAssertTrue(show.waitForExistence(timeout: 10), "The sheet button must exist")
        show.tap()
        let sheetStatus = app.staticTexts["sheet.status"]
        XCTAssertTrue(sheetStatus.waitForExistence(timeout: 10), "The sheet must be presented")
        Thread.sleep(forTimeInterval: 2.0)                      // the app logs frames + calls after 1 s
        let report = "SWA_UI_sheet_status=\(text(sheetStatus.frame))\n"
        print(report)
        let lines = XCTAttachment(string: report)
        lines.name = "swiftui-alignment-guides-sheet"
        lines.lifetime = .keepAlways
        add(lines)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-alignment-guides-sheet-complete"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testZAlignmentEdgesReportFramesAndLayoutCalls() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["guides.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The alignment guides fixture must appear")
        expectation(for: NSPredicate(format: "label == %@", "SWA_DONE"), evaluatedWith: status)
        waitForExpectations(timeout: 20)

        let edges = app.buttons["guides.edges"]
        XCTAssertTrue(edges.waitForExistence(timeout: 10), "The edges button must exist")
        edges.tap()
        let edgesStatus = app.staticTexts["edges.status"]
        XCTAssertTrue(edgesStatus.waitForExistence(timeout: 10), "The edges sheet must be presented")
        Thread.sleep(forTimeInterval: 2.0)                      // the app logs frames + calls after 1 s
        print("SWE_UI_edges_status=\(text(edgesStatus.frame))\n")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-alignment-guides-edges"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    private func text(_ frame: CGRect) -> String {
        String(format: "%.2f,%.2f,%.2f,%.2f", frame.minX, frame.minY, frame.width, frame.height)
    }
}
