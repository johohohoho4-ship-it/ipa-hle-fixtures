#import <XCTest/XCTest.h>
#import <objc/runtime.h>

// J7: the app is expected to crash on purpose. XCTest normally fails a test as
// soon as the app under test dies, so the automatic crash report is replaced by
// a no-op (the same approach Crashpad and KSCrash use for intentional crashes).
// The test then proves the terminated process itself with app.state.
@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

+ (void)load {
    Class impl = NSClassFromString(@"XCUIApplicationImpl");
    SEL crashSelector = NSSelectorFromString(@"handleCrashUnderSymbol:");
    if (impl == Nil || ![impl instancesRespondToSelector:crashSelector]) {
        NSLog(@"J7: XCUIApplicationImpl does not expose handleCrashUnderSymbol:; "
              @"the intentional crash will be reported as a test failure");
        return;
    }
    Method crash = class_getInstanceMethod(impl, crashSelector);
    method_setImplementation(crash, imp_implementationWithBlock(^(id application, id symbol) {}));
}

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testCrashActionTerminatesOnlyTheApp {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *status = app.staticTexts[@"crash.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:15.0], @"The crash fixture must appear");
    XCTAssertEqualObjects(status.label, @"READY");

    XCTAttachment *before = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    before.name = @"crash-fixture-ready";
    before.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:before];

    // The button action schedules the crash one second later; the tap returns first.
    [app.buttons[@"crash.trigger"] tap];
    NSPredicate *crashing = [NSPredicate predicateWithFormat:@"label == %@", @"CRASHING"];
    XCTestExpectation *armed = [self expectationForPredicate:crashing evaluatedWithObject:status handler:nil];
    [self waitForExpectations:@[armed] timeout:5.0];
    XCTAssertEqualObjects(status.label, @"CRASHING");

    // Only the process state is polled here: the app is expected to die and
    // element queries would report "application is not running".
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:15.0];
    while (app.state != XCUIApplicationStateNotRunning && deadline.timeIntervalSinceNow > 0) {
        [NSThread sleepForTimeInterval:0.1];
    }
    XCTAssertEqual(app.state, XCUIApplicationStateNotRunning,
                   @"The crash action must terminate the app process");

    // The test runner is the native stand-in for the workbench: it survives the
    // app crash and can launch the same binary again.
    [app launch];
    XCTAssertTrue([status waitForExistenceWithTimeout:15.0], @"The fixture must start again after the crash");
    XCTAssertEqualObjects(status.label, @"READY");
}

@end
