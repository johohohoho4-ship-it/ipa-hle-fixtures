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
    ///    the row is open; then tap the status line inside the SwiftUI view and
    ///    record whether that closes the row. The UIKit button's title shows
    ///    whether the tap reached it and the test records whether the row's
    ///    buttons survive;
    /// 3. swipe the partly clipped ``Clip 2`` (its row is 32 of 44 points
    ///    visible), tap the hidden lower band of its ``Delete`` button (below
    ///    the clip, over the UIKit button below it) and then, if the row is
    ///    still open, the visible part of ``Delete`` → action ``delete.clip.2``;
    /// 4. swipe the row cut by its own List's edge (``Cut 1`` shows 18 of 44
    ///    points) and tap its visible part;
    /// 5. swipe a row of a List inside a SwiftUI ``ScrollView`` (``NestedS 0``);
    /// 6. swipe a row of a List whose hosting view sits in a UIKit
    ///    ``UIScrollView`` (``NestedUI 0``).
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
            // A tap inside the SwiftUI view, on the status line above the List, closes it.
            tapPoint(app, x: status.frame.midX, y: status.frame.midY)
            Thread.sleep(forTimeInterval: 1.0)
            lines.append("SHC_UI_2_inside_buttons=\(app.buttons["Delete"].exists ? "open" : "closed")")
            if app.buttons["Delete"].exists {
                lines.append("SHC_UI_2_inside_fallback=row")
                hosted1.tap()
                waitGone(app.buttons["Delete"])
                Thread.sleep(forTimeInterval: 1.0)
            }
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

        // 4. A row cut by its own List's edge: row 1 shows 18 of its 44 points.
        let cut1 = app.staticTexts["Cut 1"]
        if cut1.waitForExistence(timeout: 5) {
            let cutView = app.otherElements["shc.cut"]
            let bottom = cutView.exists ? cutView.frame.maxY : cut1.frame.maxY
            lines.append("SHC_UI_4_row=\(text(cut1.frame))")
            lines.append("SHC_UI_4_view=\(text(cutView.exists ? cutView.frame : cut1.frame))")
            dragPoint(app, x: cut1.frame.midX, y: min(cut1.frame.midY, bottom - 6))
            let opened = app.buttons["Delete"].waitForExistence(timeout: 5)
            lines.append("SHC_UI_4_open=\(opened ? "open" : "closed")")
            if opened {
                let delete = app.buttons["Delete"].frame
                lines.append("SHC_UI_4_button.Delete=\(text(delete))")
                lines.append("SHC_UI_4_button.Flag=\(text(app.buttons["Flag"].frame))")
                shot(app, "swiftui-hosting-clip-cut-row")
                tapPoint(app, x: delete.midX, y: min(delete.midY, bottom - 6))
                waitGone(app.buttons["Delete"])
                Thread.sleep(forTimeInterval: 1.0)
            }
            lines.append("SHC_UI_4_status=\(status.label)")
        } else {
            lines.append("SHC_UI_4_row=missing")
        }

        // 5. A List inside a SwiftUI ScrollView (nested scrolling).
        let nestedS0 = app.staticTexts["NestedS 0"]
        if nestedS0.waitForExistence(timeout: 5) {
            lines.append("SHC_UI_5_row=\(text(nestedS0.frame))")
            dragRow(nestedS0)
            let opened = app.buttons["Delete"].waitForExistence(timeout: 5)
            lines.append("SHC_UI_5_open=\(opened ? "open" : "closed")")
            if opened {
                let delete = app.buttons["Delete"].frame
                lines.append("SHC_UI_5_button.Delete=\(text(delete))")
                shot(app, "swiftui-hosting-clip-nested-scroll")
                tapPoint(app, x: delete.midX, y: delete.midY)
                waitGone(app.buttons["Delete"])
                Thread.sleep(forTimeInterval: 1.0)
            }
            lines.append("SHC_UI_5_status=\(status.label)")
        } else {
            lines.append("SHC_UI_5_row=missing")
        }

        // 6. A List whose hosting view sits in a UIKit UIScrollView (nested scrolling).
        let nestedUI0 = app.staticTexts["NestedUI 0"]
        if nestedUI0.waitForExistence(timeout: 5) {
            lines.append("SHC_UI_6_row=\(text(nestedUI0.frame))")
            dragRow(nestedUI0)
            let opened = app.buttons["Delete"].waitForExistence(timeout: 5)
            lines.append("SHC_UI_6_open=\(opened ? "open" : "closed")")
            if opened {
                let delete = app.buttons["Delete"].frame
                lines.append("SHC_UI_6_button.Delete=\(text(delete))")
                shot(app, "swiftui-hosting-clip-nested-uikit")
                tapPoint(app, x: delete.midX, y: delete.midY)
                waitGone(app.buttons["Delete"])
                Thread.sleep(forTimeInterval: 1.0)
            }
            lines.append("SHC_UI_6_status=\(status.label)")
        } else {
            lines.append("SHC_UI_6_row=missing")
        }

        let report = lines.joined(separator: "\n") + "\n"
        print(report)
        let frames = XCTAttachment(string: report)
        frames.name = "swiftui-hosting-clip-frames"
        frames.lifetime = .keepAlways
        add(frames)
    }

    func testMovedHostGlobalGeometry() throws {
        let app = XCUIApplication()
        app.launchEnvironment["IPA_HLE_H6_GLOBAL_MOVE"] = "1"
        app.launch()

        let status = app.staticTexts["shc.global.result"]
        XCTAssertTrue(status.waitForExistence(timeout: 20))
        wait(for: status, "complete")
        let report = try XCTUnwrap(status.value as? String)
        let attachment = XCTAttachment(string: report + "\n")
        attachment.name = "swiftui-hosting-global-move"
        attachment.lifetime = .keepAlways
        add(attachment)

        let phases = ["before", "host", "host-state", "parent", "parent-state", "window", "window-state"]
        let rows = report.split(separator: "\n")
        XCTAssertEqual(rows.count, phases.count)
        for (row, phase) in zip(rows, phases) {
            XCTAssertTrue(row.hasPrefix("SHCG_\(phase) "))
            XCTAssertTrue(row.contains(" same=1 "), "The host size and its safe area must stay fixed: \(row)")
        }
    }

    /// The last two native H6 questions (P3-2/P3-4 of Sol's core review of
    /// ``fcf4af23``), in the opt-in probe `IPA_HLE_H6_WIDE_STACKED`:
    ///
    /// 1. A wide List row (the full hosting width, two 74-point buttons) gets a
    ///    drag of exactly 120 points. If that does not open the row, a drag of
    ///    196.5 points (0.85 → 0.35 of the window) follows; the revealed
    ///    ``Delete`` is tapped either way.
    /// 2. A List inside two stacked vertical SwiftUI ``ScrollView``s gets the
    ///    usual drag (0.9 → 0.2 of the row); the revealed ``Delete`` is tapped.
    func testWideRowAndStackedScrollViews() {
        let app = XCUIApplication()
        app.launchEnvironment["IPA_HLE_H6_WIDE_STACKED"] = "1"
        app.launch()

        let status = app.staticTexts["shc.probe.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The wide/stacked probe must appear")
        wait(for: status, "ready")

        var lines: [String] = []

        // 1. A 120-point drag on a wide two-button row.
        let wide0 = app.staticTexts["Wide 0"]
        XCTAssertTrue(wide0.waitForExistence(timeout: 10), "Wide 0 must exist")
        lines.append("SHC_UI_W1_row=\(text(wide0.frame))")
        let window = app.windows.firstMatch
        let startX = window.frame.width * 0.85
        let dragY = wide0.frame.midY
        lines.append("SHC_UI_W1_drag_points=\(String(format: "%.2f", startX)),\(String(format: "%.2f", startX - 120)),\(String(format: "%.2f", dragY))")
        dragExact(app, y: dragY, distance: 120)
        Thread.sleep(forTimeInterval: 1.0)
        let opened120 = app.buttons["Delete"].exists
        lines.append("SHC_UI_W1_drag120=\(opened120 ? "open" : "closed")")
        lines.append("SHC_UI_W1_status=\(status.label)")
        if !opened120 {
            drag(app, wide0, from: 0.85, to: 0.35)
            let openedLong = app.buttons["Delete"].waitForExistence(timeout: 10)
            Thread.sleep(forTimeInterval: 1.0)
            lines.append("SHC_UI_W1_drag196=\(openedLong ? "open" : "closed")")
        }
        if app.buttons["Delete"].exists {
            let delete = app.buttons["Delete"].frame
            lines.append("SHC_UI_W1_button.Delete=\(text(delete))")
            lines.append("SHC_UI_W1_button.Flag=\(text(app.buttons["Flag"].frame))")
            shot(app, "swiftui-hosting-clip-wide-row")
            app.buttons["Delete"].tap()
            waitGone(app.buttons["Delete"])
            Thread.sleep(forTimeInterval: 1.0)
        }
        lines.append("SHC_UI_W1_final_status=\(status.label)")

        // 2. A List in two stacked vertical ScrollViews.
        let stack0 = app.staticTexts["Stack 0"]
        if stack0.waitForExistence(timeout: 5) {
            lines.append("SHC_UI_S4_row=\(text(stack0.frame))")
            dragRow(stack0)
            let opened = app.buttons["Delete"].waitForExistence(timeout: 10)
            Thread.sleep(forTimeInterval: 1.0)
            lines.append("SHC_UI_S4_open=\(opened ? "open" : "closed")")
            if opened {
                let delete = app.buttons["Delete"].frame
                lines.append("SHC_UI_S4_button.Delete=\(text(delete))")
                shot(app, "swiftui-hosting-clip-stacked")
                tapPoint(app, x: delete.midX, y: delete.midY)
                waitGone(app.buttons["Delete"])
                Thread.sleep(forTimeInterval: 1.0)
            }
            lines.append("SHC_UI_S4_status=\(status.label)")
        } else {
            lines.append("SHC_UI_S4_row=missing")
        }

        let report = lines.joined(separator: "\n") + "\n"
        print(report)
        let frames = XCTAttachment(string: report)
        frames.name = "swiftui-hosting-clip-wide-stacked"
        frames.lifetime = .keepAlways
        add(frames)
    }

    private func dragExact(_ app: XCUIApplication, y: CGFloat, distance: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let startX = window.frame.width * 0.85
        let start = origin.withOffset(CGVector(dx: startX, dy: y - window.frame.minY))
        let end = origin.withOffset(CGVector(dx: startX - distance, dy: y - window.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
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

    private func dragRow(_ element: XCUIElement) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        let end = element.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func dragPoint(_ app: XCUIApplication, x: CGFloat, y: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: x - window.frame.minX, dy: y - window.frame.minY))
        let end = origin.withOffset(CGVector(dx: x - window.frame.minX - 120, dy: y - window.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func tapPoint(_ app: XCUIApplication, x: CGFloat, y: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: x - window.frame.minX, dy: y - window.frame.minY)).tap()
    }
}
