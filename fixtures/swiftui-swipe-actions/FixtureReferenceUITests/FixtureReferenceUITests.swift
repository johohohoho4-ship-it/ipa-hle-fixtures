import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// Three controlled drags across a row (held still at the end, so the release
    /// has no velocity), each followed by a tap on one revealed button:
    /// row 0 trailing → Delete (destructive), row 1 leading → Keep (cancel),
    /// row 2 trailing → Flag (no role). The drags run at the row's vertical
    /// center from and to these fractions of the window width. The frames of
    /// the row text and of the revealed buttons (XCUIElement, screen points) go
    /// into the text attachment `swiftui-swipe-actions-frames`, each reveal
    /// into a screenshot.
    func testSwipeActionsRevealAndRun() {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["swipe.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20), "The swipe fixture must appear")
        wait(for: status, "ready")

        var lines: [String] = []
        reveal(app, 1, row: "Row 0", from: 0.85, to: 0.35, buttons: ["Delete", "Flag"], tap: "Delete",
               status: status, into: &lines)
        reveal(app, 2, row: "Row 1", from: 0.15, to: 0.65, buttons: ["Keep"], tap: "Keep",
               status: status, into: &lines)
        reveal(app, 3, row: "Row 2", from: 0.85, to: 0.35, buttons: ["Delete", "Flag"], tap: "Flag",
               status: status, into: &lines)

        let text = lines.joined(separator: "\n") + "\n"
        print(text)
        let frames = XCTAttachment(string: text)
        frames.name = "swiftui-swipe-actions-frames"
        frames.lifetime = .keepAlways
        add(frames)
        shot(app, "swiftui-swipe-actions")
    }

    private func reveal(_ app: XCUIApplication, _ number: Int, row: String, from: CGFloat, to: CGFloat,
                        buttons: [String], tap: String, status: XCUIElement, into lines: inout [String]) {
        let element = app.staticTexts[row]
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(row) must exist")
        lines.append("SWSA_UI_\(number)_before_row=\(text(element.frame))")
        drag(app, element, from: from, to: to)
        for title in buttons {
            XCTAssertTrue(app.buttons[title].waitForExistence(timeout: 10), "\(title) must be revealed")
        }
        Thread.sleep(forTimeInterval: 1.0)                      // the reveal animation is over
        lines.append("SWSA_UI_\(number)_revealed_row=\(text(element.frame))")
        for title in buttons {
            lines.append("SWSA_UI_\(number)_button.\(title)=\(text(app.buttons[title].frame))")
        }
        shot(app, "swiftui-swipe-actions-reveal-\(number)")
        app.buttons[tap].tap()
        wait(for: status, "action \(number)")
        for title in buttons {
            expectation(for: NSPredicate(format: "exists == false || hittable == false"),
                        evaluatedWith: app.buttons[title])
        }
        waitForExpectations(timeout: 20)
        Thread.sleep(forTimeInterval: 1.0)                      // the row is back in place
        lines.append("SWSA_UI_\(number)_after_row=\(text(element.frame))")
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

    private func drag(_ app: XCUIApplication, _ element: XCUIElement, from: CGFloat, to: CGFloat) {
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let y = element.frame.midY - window.frame.minY
        let start = origin.withOffset(CGVector(dx: window.frame.width * from, dy: y))
        let end = origin.withOffset(CGVector(dx: window.frame.width * to, dy: y))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }
}
