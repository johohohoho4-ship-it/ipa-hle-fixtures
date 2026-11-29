import XCTest

/// Corpus smoke test for ExplodingMonkeysCorpus (project29 / UIKit/SpriteKit/Multipeer, Unlicense, twostraws/HackingWithSwift).
final class FixtureReferenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testColdStart() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "Die App startete nicht")

        // Der LAUNCH-Button liegt im 1024x768-Spielbrett ausserhalb des
        // iPhone-Hochformatfensters; der Kaltstart wird nur ueber Vordergrund
        // und Screenshot belegt.
        let start = XCTAttachment(screenshot: app.screenshot())
        start.name = "ExplodingMonkeysCorpus-start"
        start.lifetime = .keepAlways
        add(start)
    }
}
