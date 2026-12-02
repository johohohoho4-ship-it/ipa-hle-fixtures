#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests
- (void)expectValue:(NSString *)value inApp:(XCUIApplication *)app {
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"label == %@", value];
    XCTNSPredicateExpectation *expectation = [[XCTNSPredicateExpectation alloc]
        initWithPredicate:predicate object:app.staticTexts[@"restoration.value"]];
    XCTAssertEqual([XCTWaiter waitForExpectations:@[expectation] timeout:15], XCTWaiterResultCompleted);
}
- (void)testSystemRestoresTheChangedValue {
    self.continueAfterFailure = NO;
    XCUIApplication *app = [[XCUIApplication alloc] init];
    app.launchArguments = @[@"--restoration-save"];
    [app launch];
    [self expectValue:@"Value: 0" inApp:app];
    [app.buttons[@"restoration.change"] tap];
    [self expectValue:@"Value: 37" inApp:app];
    [XCUIDevice.sharedDevice pressButton:XCUIDeviceButtonHome];
    XCTAssertTrue([app waitForState:XCUIApplicationStateNotRunning timeout:20]);
    app.launchArguments = @[@"--restoration-read"];
    [app launch];
    [self expectValue:@"Value: 37" inApp:app];
    XCTAttachment *attachment = [XCTAttachment attachmentWithScreenshot:app.screenshot];
    attachment.name = @"restored-value";
    attachment.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:attachment];
}
@end
