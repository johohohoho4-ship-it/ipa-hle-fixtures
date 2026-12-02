import XCTest

final class FixtureReferenceUITests: XCTestCase {
    /// (identifier suffix, label) of every row, top to bottom.
    private let rows = [
        ("closed.1", "closed 1"), ("closed.2", "closed 2"), ("closed.3", "closed 3"),
        ("contiguous.x", "contiguous x"), ("contiguous.y", "contiguous y"),
        ("slice.b", "slice b"), ("slice.c", "slice c"),
        ("reversed.d", "reversed d"), ("reversed.c", "reversed c"), ("reversed.b", "reversed b"),
        ("reversed.a", "reversed a"),
        ("sorted.ben", "sorted ben=7"), ("sorted.mia", "sorted mia=3"), ("sorted.zoe", "sorted zoe=1"),
    ]

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// Frames in points of the window, as the HLE layout must reproduce them.
    private func logFrame(_ element: XCUIElement, _ name: String) {
        let f = element.frame
        print("FE_UI_FRAME \(name) x=\(f.origin.x) y=\(f.origin.y) w=\(f.size.width) h=\(f.size.height)")
    }

    func testForEachShowsEveryCollectionInOrder() {
        let app = XCUIApplication()
        app.launch()

        let first = app.staticTexts["foreach.closed.1"]
        XCTAssertTrue(first.waitForExistence(timeout: 15), "The ForEach rows must appear")
        logFrame(app.windows.firstMatch, "window")
        var previous = -CGFloat.greatestFiniteMagnitude
        for (suffix, label) in rows {
            let row = app.staticTexts["foreach." + suffix]
            XCTAssertTrue(row.exists, suffix)
            XCTAssertEqual(row.label, label)
            XCTAssertGreaterThan(row.frame.minY, previous, "rows stack in data order")
            previous = row.frame.minY
            logFrame(row, suffix)
        }

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "swiftui-foreach"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
