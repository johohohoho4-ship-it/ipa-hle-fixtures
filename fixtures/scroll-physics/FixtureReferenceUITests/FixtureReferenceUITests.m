#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests
- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)expect:(NSString *)label app:(XCUIApplication *)app {
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"label == %@", label];
    [self expectationForPredicate:predicate evaluatedWithObject:app.staticTexts[@"physics.status"] handler:nil];
    [self waitForExpectationsWithTimeout:10 handler:nil];
}

- (void)testProfileTrajectories {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    [self expect:@"F9 ready" app:app];
    NSArray<NSString *> *names = @[@"normal", @"fast", @"clamp", @"bounce",
                                   @"short-y", @"short-x", @"short-locked", @"short-disabled"];
    XCUICoordinate *origin = [app coordinateWithNormalizedOffset:CGVectorMake(0, 0)];
    for (NSInteger index = 0; index < names.count; index++) {
        NSString *name = names[index];
        [app.buttons[@"physics.next"] tap];
        [self expect:[@"F9 ready " stringByAppendingString:name] app:app];
        BOOL held = index >= 4;
        BOOL horizontal = index == 5;
        CGVector startOffset = horizontal ? CGVectorMake(100, 260) : CGVectorMake(145, 270);
        CGVector endOffset = horizontal ? CGVectorMake(210, 260) :
                            (held ? CGVectorMake(145, 380) : CGVectorMake(145, 160));
        XCUICoordinate *start = [origin coordinateWithOffset:startOffset];
        XCUICoordinate *end = [origin coordinateWithOffset:endOffset];
        [start pressForDuration:.1 thenDragToCoordinate:end
                       withVelocity:held ? 140.0 : 760.0 thenHoldForDuration:held ? .5 : 0.0];
        if (index < 6) [self expect:[@"F9 settled " stringByAppendingString:name] app:app];
        [app.buttons[@"physics.finish"] tap];
        [self expect:[@"F9 done " stringByAppendingString:name] app:app];
    }
}
@end
