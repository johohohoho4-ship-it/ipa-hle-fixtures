#import <XCTest/XCTest.h>
@interface FixtureReferenceUITests : XCTestCase
@end
@implementation FixtureReferenceUITests
- (void)setUp { [super setUp]; self.continueAfterFailure = NO; }
- (void)testUIViewAnimations {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    XCTAssertTrue([app.staticTexts[@"uva.status"] waitForExistenceWithTimeout:15]);
    for (NSString *name in @[@"linear", @"spring", @"transition"]) {
        [app.buttons[[NSString stringWithFormat:@"uva.%@", name]] tap];
        [NSThread sleepForTimeInterval:0.2];
        XCTAttachment *during = [XCTAttachment attachmentWithScreenshot:app.screenshot];
        during.name = [NSString stringWithFormat:@"uiview-animation-%@-during", name];
        during.lifetime = XCTAttachmentLifetimeKeepAlways;
        [self addAttachment:during];
        [NSThread sleepForTimeInterval:0.7];
        XCTAttachment *after = [XCTAttachment attachmentWithScreenshot:app.screenshot];
        after.name = [NSString stringWithFormat:@"uiview-animation-%@-after", name];
        after.lifetime = XCTAttachmentLifetimeKeepAlways;
        [self addAttachment:after];
    }
}
@end
