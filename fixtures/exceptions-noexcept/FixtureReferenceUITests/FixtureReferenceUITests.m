#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

/// C7: tapping the button calls a `noexcept` function that throws. Natively
/// std::terminate aborts the app; the test waits until it is not running and
/// keeps a screenshot of the ready screen.
- (void)testThrowFromNoexceptTerminatesTheApp {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"ex3n.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:15.0], @"The noexcept fixture must appear");

    XCUIElement *status = app.staticTexts[@"ex3n.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"ready");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"exceptions-noexcept-ready";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];

    XCUIElement *button = app.buttons[@"ex3n.throw"];
    XCTAssertTrue([button waitForExistenceWithTimeout:5.0]);
    [button tap];

    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:30.0];
    while (app.state != XCUIApplicationStateNotRunning && [deadline timeIntervalSinceNow] > 0.0) {
        [NSThread sleepForTimeInterval:0.5];
    }
    XCTAssertEqual(app.state, XCUIApplicationStateNotRunning,
                   @"A throw out of a noexcept function must terminate the app");
}

@end
