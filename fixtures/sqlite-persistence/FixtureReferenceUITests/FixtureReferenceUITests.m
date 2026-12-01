#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testSQLitePersistenceAcrossARestart {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"sqlitepersistence.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The sqlite-persistence fixture must appear");
    XCTAssertEqualObjects(title.label, @"SQLite restart");

    XCUIElement *status = app.staticTexts[@"sqlitepersistence.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"SQ_READY");
    [app.buttons[@"Run SQLite"] tap];
    XCTAssertEqualObjects(status.label, @"SQ_WRITE");
    [app terminate];
    [app launch];
    XCTAssertTrue([status waitForExistenceWithTimeout:10.0]);
    XCTAssertEqualObjects(status.label, @"SQ_READY");
    [app.buttons[@"Run SQLite"] tap];
    XCTAssertEqualObjects(status.label, @"SQ_READ");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"sqlite-persistence-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
