#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)expectStatus:(XCUIApplication *)app label:(NSString *)label {
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"label == %@", label];
    XCTNSPredicateExpectation *expectation =
        [[XCTNSPredicateExpectation alloc] initWithPredicate:predicate object:app.staticTexts[@"rot.status"]];
    XCTAssertEqual([XCTWaiter waitForExpectations:@[expectation] timeout:20.0],
                   XCTWaiterResultCompleted, @"rot.status did not become %@", label);
}

- (void)attach:(XCUIApplication *)app name:(NSString *)name {
    XCTAttachment *shot = [XCTAttachment attachmentWithScreenshot:app.screenshot];
    shot.name = name;
    shot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:shot];
}

- (void)testRotationLifecyclePortraitLandscapeAndBack {
    XCUIDevice.sharedDevice.orientation = UIDeviceOrientationPortrait;
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    @try {
        XCTAssertTrue([app.staticTexts[@"rot.status"] waitForExistenceWithTimeout:20.0],
                      @"rot.status label must appear");
        [self expectStatus:app label:@"PORTRAIT_READY"];
        [self attach:app name:@"rotation-portrait-initial"];

        XCUIDevice.sharedDevice.orientation = UIDeviceOrientationLandscapeLeft;
        [self expectStatus:app label:@"LANDSCAPE_1"];
        [self attach:app name:@"rotation-landscape-left"];

        XCUIDevice.sharedDevice.orientation = UIDeviceOrientationPortrait;
        [self expectStatus:app label:@"PORTRAIT_2"];
        [self attach:app name:@"rotation-portrait-restored-1"];

        XCUIDevice.sharedDevice.orientation = UIDeviceOrientationLandscapeRight;
        [self expectStatus:app label:@"LANDSCAPE_3"];
        [self attach:app name:@"rotation-landscape-right"];

        XCUIDevice.sharedDevice.orientation = UIDeviceOrientationPortrait;
        [self expectStatus:app label:@"PORTRAIT_4"];
        [self attach:app name:@"rotation-portrait-restored-2"];
    } @finally {
        XCUIDevice.sharedDevice.orientation = UIDeviceOrientationPortrait;
    }
}

@end
