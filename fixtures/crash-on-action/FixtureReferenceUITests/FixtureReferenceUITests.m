#import <XCTest/XCTest.h>
#import <dlfcn.h>
#import <objc/runtime.h>

// J7: the app is expected to crash on purpose. XCTest normally fails a test as
// soon as the app under test dies, so the automatic crash report and the EDO
// connection error are replaced by no-ops (the same recipe Crashpad and KSCrash
// use for intentional crashes). The test then proves the terminated process
// itself with app.state.
typedef void (^EDOClientErrorHandler)(NSError *error);
typedef void (*EDOSetClientErrorHandlerFunction)(EDOClientErrorHandler handler);

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

+ (void)setUp {
    [super setUp];
    [self swizzleSelector:@selector(handleCrashUnderSymbol:)
                 ofClass:(Class)objc_getClass("XCUIApplicationImpl")];
    [self swizzleSelector:@selector(mayTerminateOutOfBandWithoutCrashReport)
                 ofClass:(Class)objc_getClass("XCUIApplicationProcess")];
    EDOSetClientErrorHandlerFunction setErrorHandler =
        (EDOSetClientErrorHandlerFunction)dlsym(RTLD_DEFAULT, "EDOSetClientErrorHandler");
    if (setErrorHandler != NULL) {
        setErrorHandler(^(NSError *error) {});   // the app's death is expected, not an error
    } else {
        NSLog(@"J7: EDOSetClientErrorHandler is unavailable; EDO may fail the intentional crash test");
    }
}

+ (void)swizzleSelector:(SEL)selector ofClass:(Class)target {
    if (target == Nil) {
        NSLog(@"J7: target class for %@ is missing", NSStringFromSelector(selector));
        return;
    }
    SEL replacementSelector = selector;
    Method original = class_getInstanceMethod(target, selector);
    Method replacement = class_getInstanceMethod([self class], replacementSelector);
    if (original == NULL || replacement == NULL) {
        NSLog(@"J7: %@ does not expose %@; the intentional crash cannot be tolerated",
              NSStringFromClass(target), NSStringFromSelector(selector));
        return;
    }
    method_exchangeImplementations(original, replacement);
}

- (void)handleCrashUnderSymbol:(id)symbol {
}

- (BOOL)mayTerminateOutOfBandWithoutCrashReport {
    return YES;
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
