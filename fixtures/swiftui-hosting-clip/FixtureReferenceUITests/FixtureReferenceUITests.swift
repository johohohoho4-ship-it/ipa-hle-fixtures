import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// A List in an offset ``UIHostingController`` and a List whose hosting
    /// controller view is taller than its clipping container:
    ///
    /// 1. swipe ``Hosted 0``, tap the revealed ``Delete`` → action
    ///    ``delete.hosted.0``;
    /// 2. swipe ``Hosted 1``, then tap the UIKit button beside the controller's
    ///    view (the row stays inside the view; the button is outside it) while
    ///    the row is open. The UIKit button's title shows whether the tap
    ///    reached it and the test records whether the row's buttons survive;
    /// 3. swipe the partly clipped ``Clip 2`` (its row is 32 of 44 points
    ///    visible), tap the hidden lower band of its ``Delete`` button (below
    ///    the clip, over the UIKit button below it) and then, if the row is
    ///    still open, the visible part of ``Delete`` → action ``delete.clip.2``.
    ///
    /// Every frame and every state goes into the text attachment
    /// ``swiftui-hosting-clip-frames``; each step gets a screenshot.
    func testHostedAndClippedList() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["shc.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The hosting clip fixture must appear")
        wait(for: status, "ready")

        var lines: [String] = []

        // 1. A full swipe in the hosting controller's view.
        let hosted0 = app.staticTexts["Hosted 0"]
        XCTAssertTrue(hosted0.waitForExistence(timeout: 10), "Hosted 0 must exist")
        lines.append("SHC_UI_1_before_row=\(text(hosted0.frame))")
        drag(app, hosted0, from: 0.85, to: 0.35)
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 10), "Delete must be revealed")
        XCTAssertTrue(app.buttons["Flag"].waitForExistence(timeout: 10), "Flag must be revealed")
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_1_revealed_row=\(text(hosted0.frame))")
        lines.append("SHC_UI_1_button.Delete=\(text(app.buttons["Delete"].frame))")
        lines.append("SHC_UI_1_button.Flag=\(text(app.buttons["Flag"].frame))")
        shot(app, "swiftui-hosting-clip-hosted-reveal")
        app.buttons["Delete"].tap()
        wait(for: status, "action 1")
        waitGone(app.buttons["Delete"])
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_1_after_row=\(text(hosted0.frame))")
        lines.append("SHC_UI_1_status=\(status.label)")

        // 2. Swipe open, then tap the UIKit button beside the controller's view.
        let hosted1 = app.staticTexts["Hosted 1"]
        XCTAssertTrue(hosted1.waitForExistence(timeout: 10), "Hosted 1 must exist")
        lines.append("SHC_UI_2_before_row=\(text(hosted1.frame))")
        drag(app, hosted1, from: 0.85, to: 0.35)
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 10), "Delete must be revealed")
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_2_revealed_row=\(text(hosted1.frame))")
        lines.append("SHC_UI_2_button.Delete=\(text(app.buttons["Delete"].frame))")
        let beside = app.buttons["shc.uikit.beside"]
        XCTAssertTrue(beside.waitForExistence(timeout: 10), "The UIKit button beside must exist")
        beside.tap()
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_2_beside_label=\(beside.label)")
        lines.append("SHC_UI_2_buttons_after=\(app.buttons["Delete"].exists ? "open" : "closed")")
        lines.append("SHC_UI_2_status=\(status.label)")
        shot(app, "swiftui-hosting-clip-beside-open-row")
        if app.buttons["Delete"].exists {
            hosted1.tap()                                   // natively closes the open row
            waitGone(app.buttons["Delete"])
            Thread.sleep(forTimeInterval: 1.0)
        }
        lines.append("SHC_UI_2_after_row=\(text(hosted1.frame))")

        // 3. A row of the clipped list: 32 of its 44 points are visible.
        let clip2 = app.staticTexts["Clip 2"]
        XCTAssertTrue(clip2.waitForExistence(timeout: 10), "Clip 2 must exist")
        lines.append("SHC_UI_3_before_row=\(text(clip2.frame))")
        drag(app, clip2, from: 0.85, to: 0.35)
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 10), "Delete must be revealed")
        XCTAssertTrue(app.buttons["Flag"].waitForExistence(timeout: 10), "Flag must be revealed")
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_3_revealed_row=\(text(clip2.frame))")
        let delete = app.buttons["Delete"].frame
        lines.append("SHC_UI_3_button.Delete=\(text(delete))")
        lines.append("SHC_UI_3_button.Flag=\(text(app.buttons["Flag"].frame))")
        shot(app, "swiftui-hosting-clip-clipped-reveal")
        let below = app.buttons["shc.uikit.below"]
        XCTAssertTrue(below.waitForExistence(timeout: 10), "The UIKit button below must exist")
        XCTAssertGreaterThan(delete.maxY, below.frame.minY, "Delete must reach below the clip")
        // The lower band of Delete lies below the clip, over the UIKit button.
        tapPoint(app, x: delete.midX, y: below.frame.minY + 5)
        Thread.sleep(forTimeInterval: 1.0)
        lines.append("SHC_UI_3_below_label=\(below.label)")
        lines.append("SHC_UI_3_buttons_after_hidden=\(app.buttons["Delete"].exists ? "open" : "closed")")
        lines.append("SHC_UI_3_status=\(status.label)")
        if app.buttons["Delete"].exists {
            tapPoint(app, x: delete.midX, y: delete.minY + 10)   // its visible part
        } else {
            lines.append("SHC_UI_3_reswipe=1")              // the hidden tap closed the row
            drag(app, clip2, from: 0.85, to: 0.35)
            XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 10), "Delete must be revealed")
            Thread.sleep(forTimeInterval: 1.0)
            let again = app.buttons["Delete"].frame
            lines.append("SHC_UI_3_reswipe_button.Delete=\(text(again))")
            tapPoint(app, x: again.midX, y: again.minY + 10)
        }
        waitGone(app.buttons["Delete"])
        Thread.sleep(forTimeInterval: 1.0)
        XCTAssertNotEqual(status.label, "ready", "The clip row's visible Delete must run its action")
        lines.append("SHC_UI_3_after_row=\(text(clip2.frame))")
        lines.append("SHC_UI_3_final_status=\(status.label)")
        shot(app, "swiftui-hosting-clip-final")

        let report = lines.joined(separator: "\n") + "\n"
        print(report)
        let frames = XCTAttachment(string: report)
        frames.name = "swiftui-hosting-clip-frames"
        frames.lifetime = .keepAlways
        add(frames)
    }

    private func text(_ frame: CGRect) -> String {
        String(format: "%.2f,%.2f,%.2f,%.2f", frame.minX, frame.minY, frame.width, frame.height)
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    private func wait(for status: XCUIElement, _ label: String) {
        expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: status)
        waitForExpectations(timeout: 20)
    }

    private func waitGone(_ element: XCUIElement) {
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        waitForExpectations(timeout: 20)
    }

    private func drag(_ app: XCUIApplication, _ element: XCUIElement, from: CGFloat, to: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let y = element.frame.midY - window.frame.minY
        let start = origin.withOffset(CGVector(dx: window.frame.width * from, dy: y))
        let end = origin.withOffset(CGVector(dx: window.frame.width * to, dy: y))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func tapPoint(_ app: XCUIApplication, x: CGFloat, y: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: x - window.frame.minX, dy: y - window.frame.minY)).tap()
    }
}
