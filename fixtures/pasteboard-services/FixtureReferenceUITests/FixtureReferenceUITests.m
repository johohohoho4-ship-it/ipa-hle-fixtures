#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testPasteboardServicesMeasurementCompletes {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"pasteboardservices.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The pasteboard-services fixture must appear");
    XCTAssertEqualObjects(title.label, @"Pasteboard and device");

    XCUIElement *status = app.staticTexts[@"pasteboardservices.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"I11_DONE");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"pasteboard-services-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
