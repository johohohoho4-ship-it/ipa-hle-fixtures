#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testSwiftMetadataDumpCompletes {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"swiftmetadata.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The metadata fixture must appear");
    XCTAssertEqualObjects(title.label, @"Swift metadata");

    XCUIElement *status = app.staticTexts[@"swiftmetadata.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"MD_DONE");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"swift-metadata-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
