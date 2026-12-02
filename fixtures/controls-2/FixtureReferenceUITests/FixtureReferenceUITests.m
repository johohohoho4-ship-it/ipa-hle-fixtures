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

- (void)waitForStatus:(XCUIApplication *)app equals:(NSString *)expected {
    XCUIElement *label = app.staticTexts[@"f14.status"];
    NSPredicate *match = [NSPredicate predicateWithFormat:@"label == %@", expected];
    [self waitForExpectations:@[[self expectationForPredicate:match evaluatedWithObject:label handler:nil]] timeout:20];
}

- (void)testControlsAndSearch {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    XCTAssertTrue([app.staticTexts[@"f14.status"] waitForExistenceWithTimeout:15]);
    [self shot:app name:@"1-start"];

    // Phase 1: Standalone UISearchBar — delegate begin, character veto ('x'), textDidChange, scope, search key, cancel.
    XCUIElement *search = app.searchFields[@"f14.search.field"];
    XCTAssertTrue([search waitForExistenceWithTimeout:10]);
    [search tap];
    [search typeText:@"axbc"];
    [self waitForStatus:app equals:@"SEARCH=abc"];
    [self shot:app name:@"2-search"];

    XCUIElement *openScope = app.buttons[@"Open"];
    XCTAssertTrue([openScope waitForExistenceWithTimeout:10]);
    [openScope tap];
    [self waitForStatus:app equals:@"SCOPE=1"];
    [self shot:app name:@"3-scope"];

    [search typeText:@"\n"];
    [self waitForStatus:app equals:@"SB_SEARCH=abc"];

    XCUIElement *sbCancel = app.buttons[@"Cancel"].firstMatch;
    XCTAssertTrue([sbCancel waitForExistenceWithTimeout:10]);
    [sbCancel tap];
    [self waitForStatus:app equals:@"SB_CANCELLED"];
    [self shot:app name:@"4-sb-cancel"];

    // Phase 2: UISearchController in navigationItem — activate, updateSearchResults, type, scope, cancel/dismiss.
    XCUIElement *scSearch = app.searchFields[@"f14.sc.field"];
    XCTAssertTrue([scSearch waitForExistenceWithTimeout:10]);
    [scSearch tap];
    [self waitForStatus:app equals:@"SC_ACTIVE"];
    [self shot:app name:@"5-sc-active"];

    [scSearch typeText:@"hi"];
    [self waitForStatus:app equals:@"SC_UPD=hi scope=0"];
    [self shot:app name:@"6-sc-typed"];

    XCUIElement *favScope = app.buttons[@"Fav"];
    XCTAssertTrue([favScope waitForExistenceWithTimeout:10]);
    [favScope tap];
    [self waitForStatus:app equals:@"SC_UPD=hi scope=1"];
    [self shot:app name:@"7-sc-scope"];

    XCUIElement *scCancel = app.buttons[@"Cancel"].firstMatch;
    XCTAssertTrue([scCancel waitForExistenceWithTimeout:10]);
    [scCancel tap];
    [self waitForStatus:app equals:@"SC_DISMISSED"];
    [self shot:app name:@"8-sc-dismissed"];
}

@end
