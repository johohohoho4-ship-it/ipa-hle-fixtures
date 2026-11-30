#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testNumberFormatterStylesMeasurementCompletes {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"numberformatterstyles.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The number-formatter-styles fixture must appear");
    XCTAssertEqualObjects(title.label, @"NSNumberFormatter styles");

    XCUIElement *status = app.staticTexts[@"numberformatterstyles.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"D7_NF_DONE");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"number-formatter-styles-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
