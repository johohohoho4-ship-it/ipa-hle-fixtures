#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end
@implementation FixtureReferenceUITests
- (void)attachScreen:(NSString *)name {
    XCTAttachment *attachment = [XCTAttachment attachmentWithScreenshot:XCUIScreen.mainScreen.screenshot];
    attachment.name = name;
    attachment.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:attachment];
}

- (void)testOnsetResumeAndCrossDissolve {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    XCUIElement *onset = app.buttons[@"rest.onset"];
    XCTAssertTrue([onset waitForExistenceWithTimeout:15]);
    [onset tap];
    [NSThread sleepForTimeInterval:0.45];
    [app.buttons[@"rest.resume"] tap];
    [NSThread sleepForTimeInterval:1.0];
    [self attachScreen:@"rest-transition-initial"];
    [app.buttons[@"rest.transition"] tap];
    [NSThread sleepForTimeInterval:2.4];
    [self attachScreen:@"rest-transition-early"];
    [NSThread sleepForTimeInterval:1.7];
    [self attachScreen:@"rest-transition-middle"];
    [NSThread sleepForTimeInterval:1.5];
    [self attachScreen:@"rest-transition-late"];
    [NSThread sleepForTimeInterval:3.0];
    [self attachScreen:@"rest-transition-settled"];
}
@end
