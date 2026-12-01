import XCTest

final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func reportTabBar(_ app: XCUIApplication, _ name: String) {
        let tabBar = app.tabBars.element(boundBy: 0)
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "tabBar \(name)")
        print("TABUI \(name) tabbar frame=\(tabBar.frame) buttons=\(tabBar.buttons.count)")
        for index in 0..<tabBar.buttons.count {
            let button = tabBar.buttons.element(boundBy: index)
            let value = String(describing: button.value ?? "nil")
            print("TABUI \(name) tab.\(index) label=\(button.label) value=\(value) selected=\(button.isSelected) frame=\(button.frame)")
        }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-tabview-\(name)"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testThreeTabsUnboundAndBadges() {
        let app = XCUIApplication()
        app.launch()

        // 1. Bound three-tab TabView(selection:)
        let status = app.staticTexts["tab.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 20))
        expectation(for: NSPredicate(format: "label == %@", "TAB_SELECTION 0"), evaluatedWith: status)
        waitForExpectations(timeout: 20)
        XCTAssertTrue(app.staticTexts["tab.one"].waitForExistence(timeout: 10))
        reportTabBar(app, "bound-one")

        let tabBar = app.tabBars.element(boundBy: 0)
        XCTAssertEqual(tabBar.buttons.count, 3)

        // Real tab-bar tap to tab 2 (index 1)
        let second = tabBar.buttons.element(boundBy: 1)
        XCTAssertTrue(second.waitForExistence(timeout: 10))
        second.tap()
        expectation(for: NSPredicate(format: "label == %@", "TAB_SELECTION 1"), evaluatedWith: status)
        waitForExpectations(timeout: 20)
        XCTAssertTrue(app.staticTexts["tab.two"].waitForExistence(timeout: 10))
        reportTabBar(app, "bound-two")

        // Real tab-bar tap to tab 3 (index 2)
        let third = tabBar.buttons.element(boundBy: 2)
        XCTAssertTrue(third.waitForExistence(timeout: 10))
        third.tap()
        expectation(for: NSPredicate(format: "label == %@", "TAB_SELECTION 2"), evaluatedWith: status)
        waitForExpectations(timeout: 20)
        XCTAssertTrue(app.staticTexts["tab.three"].waitForExistence(timeout: 10))
        reportTabBar(app, "bound-three")

        // 2. Unbound three-tab TabView(content:) without selection binding
        let unboundButton = app.buttons["tab.mode.unbound"]
        XCTAssertTrue(unboundButton.waitForExistence(timeout: 10))
        unboundButton.tap()
        XCTAssertTrue(app.staticTexts["tab.unbound.a"].waitForExistence(timeout: 10))
        reportTabBar(app, "unbound-a")

        let unboundBar = app.tabBars.element(boundBy: 0)
        XCTAssertEqual(unboundBar.buttons.count, 3)
        unboundBar.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts["tab.unbound.b"].waitForExistence(timeout: 10))
        reportTabBar(app, "unbound-b")

        unboundBar.buttons.element(boundBy: 2).tap()
        XCTAssertTrue(app.staticTexts["tab.unbound.c"].waitForExistence(timeout: 10))
        reportTabBar(app, "unbound-c")

        // 3. Badged three-tab TabView (.badge(3), .badge("New"), .badge(0))
        let badgeButton = app.buttons["tab.mode.badge"]
        XCTAssertTrue(badgeButton.waitForExistence(timeout: 10))
        badgeButton.tap()
        XCTAssertTrue(app.staticTexts["tab.badge.one"].waitForExistence(timeout: 10))
        reportTabBar(app, "badge-one")

        let badgeBar = app.tabBars.element(boundBy: 0)
        XCTAssertEqual(badgeBar.buttons.count, 3)
        badgeBar.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts["tab.badge.two"].waitForExistence(timeout: 10))
        reportTabBar(app, "badge-two")

        badgeBar.buttons.element(boundBy: 2).tap()
        XCTAssertTrue(app.staticTexts["tab.badge.three"].waitForExistence(timeout: 10))
        reportTabBar(app, "badge-three")
    }
}
