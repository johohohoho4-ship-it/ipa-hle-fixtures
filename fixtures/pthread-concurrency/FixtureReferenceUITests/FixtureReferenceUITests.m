#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testConcurrentPthreadsAndDispatchCallbacksFinish {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"pthreadconcurrency.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:15.0], @"The pthread concurrency fixture must appear");

    XCUIElement *status = app.staticTexts[@"pthreadconcurrency.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"label == %@", @"PTHREAD_CONCURRENCY_OK"];
    XCTestExpectation *expectation = [self expectationForPredicate:predicate evaluatedWithObject:status handler:nil];
    [self waitForExpectations:@[expectation] timeout:120.0];
    XCTAssertEqualObjects(status.label, @"PTHREAD_CONCURRENCY_OK");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"pthread-concurrency-four-threads-eight-blocks-three-waves-passed";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
