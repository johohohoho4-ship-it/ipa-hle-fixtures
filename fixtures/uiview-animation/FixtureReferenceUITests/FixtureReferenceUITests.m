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
        [NSThread sleepForTimeInterval:2.2];
        XCTAttachment *settled = [XCTAttachment attachmentWithScreenshot:app.screenshot];
        settled.name = [NSString stringWithFormat:@"uiview-animation-%@-settled", name];
        settled.lifetime = XCTAttachmentLifetimeKeepAlways;
        [self addAttachment:settled];
    }
}
@end
