#import <XCTest/XCTest.h>
#import <dlfcn.h>
#import <objc/runtime.h>

// C7: the app is expected to crash on purpose (std::terminate from a noexcept
// function). XCTest normally fails a test as soon as the app under test dies,
// so the automatic crash report and the EDO connection error are replaced by
// no-ops (the same recipe crash-on-action uses for intentional crashes). The
// test then proves the terminated process itself with app.state.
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
    }
}

+ (void)swizzleSelector:(SEL)selector ofClass:(Class)target {
    if (target == Nil) {
        return;
    }
    Method original = class_getInstanceMethod(target, selector);
    Method replacement = class_getInstanceMethod([self class], selector);
    if (original == NULL || replacement == NULL) {
        return;
    }
    method_exchangeImplementations(original, replacement);
}

- (void)handleCrashUnderSymbol:(id)symbol {
}

- (BOOL)mayTerminateOutOfBandWithoutCrashReport {
    return YES;
}

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

/// C7: tapping the button calls a `noexcept` function that throws. Natively
/// std::terminate aborts the app; the test waits until it is not running and
/// keeps a screenshot of the ready screen.
- (void)testThrowFromNoexceptTerminatesTheApp {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"ex3n.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:15.0], @"The noexcept fixture must appear");

    XCUIElement *status = app.staticTexts[@"ex3n.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"ready");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"exceptions-noexcept-ready";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];

    XCUIElement *button = app.buttons[@"ex3n.throw"];
    XCTAssertTrue([button waitForExistenceWithTimeout:5.0]);
    [button tap];

    XCTAssertTrue([app waitForState:XCUIApplicationStateNotRunning timeout:20.0],
                  @"A throw out of a noexcept function must terminate the app");
}

@end
