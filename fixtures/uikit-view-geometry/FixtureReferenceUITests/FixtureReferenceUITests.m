#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testNestedViewGeometryCallbacksAndLayoutOrder {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *status = app.staticTexts[@"f2.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:20.0], @"The geometry fixture must appear");
    XCTAssertEqualObjects(status.label, @"F2_OK");

    XCUIElement *leaf = app.staticTexts[@"f2.leaf.label"];
    XCTAssertTrue([leaf waitForExistenceWithTimeout:5.0], @"The transformed leaf label must exist");
    XCTAssertEqualObjects(leaf.label, @"Leaf");

    XCUIElement *order = app.staticTexts[@"f2.order"];
    XCTAssertTrue([order waitForExistenceWithTimeout:5.0], @"The fixture must publish its order");
    NSString *sequence = order.label;
    NSArray<NSString *> *expected = @[@"viewDidLoad", @"viewWillAppear",
                                      @"viewWillLayoutSubviews", @"layout:canvas",
                                      @"layout:outer", @"layout:middle", @"layout:leaf",
                                      @"viewDidLayoutSubviews", @"viewDidAppear",
                                      @"cycle:setNeedsLayout", @"cycle:layoutIfNeeded"];
    NSRange search = NSMakeRange(0, sequence.length);
    for (NSString *step in expected) {
        NSRange found = [sequence rangeOfString:step options:0 range:search];
        XCTAssertTrue(found.location != NSNotFound,
                      @"Step %@ missing after position %lu in: %@", step, (unsigned long)search.location,
                      sequence);
        if (found.location == NSNotFound) {
            return;
        }
        search = NSMakeRange(NSMaxRange(found), sequence.length - NSMaxRange(found));
    }

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"uikit-view-geometry-nested-transforms";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
