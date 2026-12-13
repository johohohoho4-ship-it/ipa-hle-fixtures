#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)shot:(XCUIApplication *)app name:(NSString *)name {
    XCTAttachment *shot = [XCTAttachment attachmentWithScreenshot:app.screenshot];
    shot.name = name;
    shot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:shot];
}

- (void)expectStatus:(NSString *)text app:(XCUIApplication *)app {
    XCUIElement *label = app.staticTexts[@"tb.status"];
    NSPredicate *match = [NSPredicate predicateWithFormat:@"label == %@", text];
    [self waitForExpectations:@[[self expectationForPredicate:match evaluatedWithObject:label handler:nil]] timeout:20];
}

- (void)testTabsSelectAndBadges {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    [self expectStatus:@"TB_DONE selected=0" app:app];
    [self shot:app name:@"1-one"];

    [app.tabBars.buttons[@"Two"] tap];
    [self expectStatus:@"TB_DONE selected=1" app:app];
    [self shot:app name:@"2-two"];

    [app.tabBars.buttons[@"One"] tap];
    [self expectStatus:@"TB_DONE selected=0" app:app];
    [self shot:app name:@"3-one-again"];

    // P2-2: the tab controller selects another tab synchronously inside its own viewDidAppear:.
    [app.buttons[@"tb.switch"] tap];
    [self expectStatus:@"TB_DONE selected=1" app:app];
    [self shot:app name:@"4-switch-in-appear"];

    // P2-1: replace the list so the selected controller disappears while its index stays valid.
    [app.buttons[@"tb.replace"] tap];
    [self expectStatus:@"TB_DONE selected=1" app:app];
    [self waitForExpectations:@[[self expectationForPredicate:
        [NSPredicate predicateWithFormat:@"exists == true"]
                                 evaluatedWithObject:app.tabBars.buttons[@"Four"] handler:nil]] timeout:20];
    [self shot:app name:@"5-replace-list"];
}

@end
