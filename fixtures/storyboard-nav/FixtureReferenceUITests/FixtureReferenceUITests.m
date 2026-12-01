#import <XCTest/XCTest.h>
@interface FixtureReferenceUITests : XCTestCase
@end
@implementation FixtureReferenceUITests
- (void)setUp { [super setUp]; self.continueAfterFailure = NO; }
- (void)shot:(XCUIApplication *)app name:(NSString *)name {
    XCTAttachment *shot = [XCTAttachment attachmentWithScreenshot:app.screenshot];
    shot.name = name;
    shot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:shot];
}
- (void)testShowSeguePushesAndPopReturns {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:15]);
    [self shot:app name:@"1-root"];
    [app.buttons[@"nav.show"] tap];
    XCTAssertTrue([app.navigationBars[@"Detail"] waitForExistenceWithTimeout:5]);
    XCTAssertEqualObjects(app.staticTexts[@"nav.detail"].label, @"Detail (from root)");
    [self shot:app name:@"2-detail"];
    [app.buttons[@"nav.pop"] tap];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:5]);
    [app.buttons[@"nav.go"] tap];
    XCTAssertTrue([app.navigationBars[@"Detail"] waitForExistenceWithTimeout:5]);
    [app.navigationBars[@"Detail"].buttons.firstMatch tap];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:5]);
    [self shot:app name:@"3-back"];
    [app.buttons[@"nav.modal"] tap];
    XCTAssertTrue([app.buttons[@"modal.close"] waitForExistenceWithTimeout:5]);
    [self shot:app name:@"4-modal"];
    [app.buttons[@"modal.close"] tap];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:5]);
    [app.buttons[@"nav.custom"] tap];
    XCTAssertTrue([app.navigationBars[@"Detail"] waitForExistenceWithTimeout:5]);
    [self shot:app name:@"5-custom"];
    [app.buttons[@"nav.pop"] tap];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:5]);
    [app.buttons[@"nav.baritems"] tap];
    [app.buttons[@"nav.show"] tap];
    XCTAssertTrue([app.buttons[@"nav.unwind"] waitForExistenceWithTimeout:5]);
    [app.buttons[@"nav.unwind"] tap];
    XCTAssertTrue([app.navigationBars[@"Root"] waitForExistenceWithTimeout:5]);
    [app.buttons[@"nav.profiles"] tap];
    XCTAssertTrue([app.staticTexts[@"nav.embedded"] waitForExistenceWithTimeout:5]);
    [self shot:app name:@"6-embed"];
    [app.buttons[@"nav.popover"] tap];
    XCTAssertTrue([app.buttons[@"popover.close"] waitForExistenceWithTimeout:5]);
    [self shot:app name:@"7-popover"];
    [app.buttons[@"popover.close"] tap];
    XCTAssertTrue([app.staticTexts[@"nav.embedded"] waitForExistenceWithTimeout:5]);
}
@end
