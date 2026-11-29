#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testBothMixedClockDeadlineOrdersOnTheMainRunLoop {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"c4.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:15.0], @"The C4 mixed-clock fixture must appear");

    XCUIElement *status = app.staticTexts[@"c4.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"label == %@", @"C4_MIX_OK"];
    XCTestExpectation *expectation = [self expectationForPredicate:predicate evaluatedWithObject:status handler:nil];
    [self waitForExpectations:@[expectation] timeout:30.0];
    XCTAssertEqualObjects(status.label, @"C4_MIX_OK");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"c4-both-mixed-clock-deadline-orders-passed";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
