import XCTest

/// Corpus smoke test for SwiftUI Kit (MIT, jordansinger/SwiftUI-Kit).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "SwiftUIKitCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
