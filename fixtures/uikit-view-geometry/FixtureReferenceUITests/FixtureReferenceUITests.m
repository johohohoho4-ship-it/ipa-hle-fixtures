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
    XCTAssertTrue([sequence hasPrefix:@"viewDidLoad,viewWillAppear,viewWillLayoutSubviews"],
                  @"The lifecycle must start in order: %@", sequence);
    for (NSString *step in @[@"layout:canvas", @"layout:outer", @"layout:middle", @"layout:leaf",
                             @"layout:hiddenLeaf", @"layout:sibling", @"layout:unclipped",
                             @"viewDidAppear", @"cycle:setNeedsLayout", @"cycle:layoutIfNeeded"]) {
        XCTAssertTrue([sequence containsString:step], @"Step %@ missing in: %@", step, sequence);
    }

    NSRange willLayout = [sequence rangeOfString:@"viewWillLayoutSubviews"];
    NSRange didLayout = [sequence rangeOfString:@"viewDidLayoutSubviews"];
    NSRange didAppear = [sequence rangeOfString:@"viewDidAppear"];
    NSRange setNeeds = [sequence rangeOfString:@"cycle:setNeedsLayout"];
    NSRange layoutIfNeeded = [sequence rangeOfString:@"cycle:layoutIfNeeded"];
    XCTAssertTrue(willLayout.location < didLayout.location,
                  @"viewWillLayoutSubviews must precede viewDidLayoutSubviews: %@", sequence);
    XCTAssertTrue(didLayout.location < didAppear.location,
                  @"viewDidLayoutSubviews must precede viewDidAppear: %@", sequence);
    XCTAssertTrue(setNeeds.location < layoutIfNeeded.location,
                  @"setNeedsLayout must precede the explicit layoutIfNeeded: %@", sequence);

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"uikit-view-geometry-nested-transforms";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
