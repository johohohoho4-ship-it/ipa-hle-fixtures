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
        [NSThread sleepForTimeInterval:0.9];
        XCTAttachment *shot = [XCTAttachment attachmentWithScreenshot:app.screenshot];
        shot.name = [NSString stringWithFormat:@"uiview-animation-%@", name];
        shot.lifetime = XCTAttachmentLifetimeKeepAlways;
        [self addAttachment:shot];
    }
}
@end
