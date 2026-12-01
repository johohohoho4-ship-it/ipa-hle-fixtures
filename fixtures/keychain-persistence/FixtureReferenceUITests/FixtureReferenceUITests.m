#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testKeychainPersistenceMeasurementCompletes {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"keychainpersistence.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The keychain-persistence fixture must appear");
    XCTAssertEqualObjects(title.label, @"Keychain restart");

    XCUIElement *status = app.staticTexts[@"keychainpersistence.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"I6_READY");
    [app.buttons[@"Check Keychain"] tap];
    XCTAssertEqualObjects(status.label, @"I6_WRITE");
    [app terminate];
    [app launch];
    XCTAssertTrue([status waitForExistenceWithTimeout:10.0]);
    XCTAssertEqualObjects(status.label, @"I6_READY");
    [app.buttons[@"Check Keychain"] tap];
    XCTAssertEqualObjects(status.label, @"I6_READ");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"keychain-persistence-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
