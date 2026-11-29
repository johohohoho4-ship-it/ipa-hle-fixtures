import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private static let screens = ["tvn.home", "tvn.detail", "tvn.library", "tvn.item.1"]

    /// The navigation bar, the tab bar and the screen texts as the test runner sees them
    /// (`TVNUI` lines in `xcodebuild-test.log`), and a screenshot.
    private func report(_ app: XCUIApplication, _ name: String) {
        let bars = app.navigationBars
        print("TVNUI \(name) bars count=\(bars.count)")
        for barIndex in 0..<bars.count {
            let bar = bars.element(boundBy: barIndex)
            print("TVNUI \(name) bar.\(barIndex) identifier=\(bar.identifier) frame=\(bar.frame)")
            for index in 0..<bar.buttons.count {
                let button = bar.buttons.element(boundBy: index)
                print("TVNUI \(name) bar.\(barIndex).button.\(index) label=\(button.label) frame=\(button.frame)")
            }
            for index in 0..<bar.staticTexts.count {
                let text = bar.staticTexts.element(boundBy: index)
                print("TVNUI \(name) bar.\(barIndex).text.\(index) label=\(text.label) frame=\(text.frame)")
            }
        }
        let tabBar = app.tabBars.element(boundBy: 0)
        print("TVNUI \(name) tabbar frame=\(tabBar.frame)")
        for index in 0..<tabBar.buttons.count {
            let button = tabBar.buttons.element(boundBy: index)
            print("TVNUI \(name) tab.\(index) label=\(button.label) selected=\(button.isSelected) frame=\(button.frame)")
        }
        for identifier in Self.screens {
            let text = app.staticTexts[identifier]
            if text.exists {
                print("TVNUI \(name) text \(identifier) frame=\(text.frame)")
            }
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "swiftui-tabview-navigation-\(name)"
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

    func testTabsKeepTheirStacks() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["tvn.home"].waitForExistence(timeout: 20))
        sleep(1)
        report(app, "home")

        // Push in the first tab, then the second tab for the first time and a push there.
        tap(app, "tvn.link.detail")
        wait(app, "tvn.detail")
        report(app, "detail")
        tapTab(app, "Library")
        wait(app, "tvn.library")
        report(app, "library")
        tap(app, "tvn.link.item")
        wait(app, "tvn.item.1")
        report(app, "item.1")

        // Back to the first tab: its pushed screen is still there; then its item tapped again.
        tapTab(app, "Home")
        wait(app, "tvn.detail")
        report(app, "detail.again")
        tapTab(app, "Home")
        sleep(2)
        report(app, "home.retap")

        // The selection written from a pushed screen's button; then the second tab tapped again.
        if !app.staticTexts["tvn.detail"].exists {
            tap(app, "tvn.link.detail")
            wait(app, "tvn.detail")
        }
        tap(app, "tvn.show.library")
        sleep(2)
        report(app, "library.again")
        tapTab(app, "Library")
        sleep(2)
        report(app, "library.retap")
    }
}
