import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private static let screens = [
        "tve.home", "tve.detail", "tve.deep", "tve.library", "tve.item.1",
        "tve.about", "tve.about.child", "tve.hidden.home", "tve.custom", "tve.route.1",
    ]

    /// Navigation bars, the four-item tab bar and the screen texts as the runner sees them
    /// (`TVEUI` lines in `xcodebuild-test.log`), plus a screenshot.
    private func report(_ app: XCUIApplication, _ name: String) {
        let bars = app.navigationBars
        print("TVEUI \(name) bars count=\(bars.count)")
        for barIndex in 0..<bars.count {
            let bar = bars.element(boundBy: barIndex)
            print("TVEUI \(name) bar.\(barIndex) identifier=\(bar.identifier) frame=\(bar.frame)")
            for index in 0..<bar.buttons.count {
                let button = bar.buttons.element(boundBy: index)
                print("TVEUI \(name) bar.\(barIndex).button.\(index) label=\(button.label) frame=\(button.frame)")
            }
            for index in 0..<bar.staticTexts.count {
                let text = bar.staticTexts.element(boundBy: index)
                print("TVEUI \(name) bar.\(barIndex).text.\(index) label=\(text.label) frame=\(text.frame)")
            }
        }
        let tabBar = app.tabBars.element(boundBy: 0)
        print("TVEUI \(name) tabbar frame=\(tabBar.frame)")
        for index in 0..<tabBar.buttons.count {
            let button = tabBar.buttons.element(boundBy: index)
            print("TVEUI \(name) tab.\(index) label=\(button.label) selected=\(button.isSelected) frame=\(button.frame)")
        }
        for identifier in Self.screens {
            let text = app.staticTexts[identifier]
            if text.exists {
                print("TVEUI \(name) text \(identifier) frame=\(text.frame)")
            }
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "swiftui-tabview-edges-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func tap(_ app: XCUIApplication, _ identifier: String) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: 10), identifier)
        button.tap()
    }

    private func tapTab(_ app: XCUIApplication, _ label: String) {
        let button = app.tabBars.element(boundBy: 0).buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 10), label)
        button.tap()
    }

    private func wait(_ app: XCUIApplication, _ identifier: String) {
        XCTAssertTrue(app.staticTexts[identifier].waitForExistence(timeout: 10), identifier)
        sleep(1)
    }

    func testTabEdges() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["tve.home"].waitForExistence(timeout: 20))
        sleep(1)
        report(app, "home")

        // A hidden subtree under the visible root, then two levels in the Home stack.
        tap(app, "tve.toggle.hidden")
        sleep(1)
        report(app, "hidden.on")
        tap(app, "tve.link.detail")
        wait(app, "tve.detail")
        report(app, "detail")
        tap(app, "tve.link.deep")
        wait(app, "tve.deep")
        report(app, "deep")

        // The Library stack, then the About tab with its nested hidden stack.
        tapTab(app, "Library")
        wait(app, "tve.library")
        report(app, "library")
        tap(app, "tve.link.item")
        wait(app, "tve.item.1")
        report(app, "item.1")
        tapTab(app, "About")
        wait(app, "tve.about")
        report(app, "about")

        // Back to Home: the two levels are still there; a reselect takes them to the root.
        tapTab(app, "Home")
        wait(app, "tve.deep")
        report(app, "deep.again")
        tapTab(app, "Home")
        sleep(2)
        report(app, "home.retap")

        // Hide the subtree again, then enable and exercise the custom Hashable path last.
        tap(app, "tve.toggle.hidden")
        sleep(1)
        report(app, "hidden.off")
        tapTab(app, "Custom")
        wait(app, "tve.custom.disabled")
        report(app, "custom.disabled")
        tap(app, "tve.enable.custom")
        wait(app, "tve.custom")
        report(app, "custom")
        tap(app, "tve.link.a")
        wait(app, "tve.route.1")
        report(app, "route.1")
        tap(app, "tve.replace.equal")
        sleep(1)
        report(app, "custom.replace")
        tap(app, "tve.append.equal")
        sleep(1)
        report(app, "custom.append")
    }
}
