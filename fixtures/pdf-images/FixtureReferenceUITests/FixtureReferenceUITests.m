#import <XCTest/XCTest.h>

@interface FixtureReferenceUITests : XCTestCase
@end

@implementation FixtureReferenceUITests

- (void)setUp {
    [super setUp];
    self.continueAfterFailure = NO;
}

- (void)testPDFImagesMeasurementCompletes {
    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];

    XCUIElement *title = app.staticTexts[@"pdfimages.title"];
    XCTAssertTrue([title waitForExistenceWithTimeout:20.0], @"The pdf-images fixture must appear");
    XCTAssertEqualObjects(title.label, @"PDF vector image");

    XCUIElement *status = app.staticTexts[@"pdfimages.status"];
    XCTAssertTrue([status waitForExistenceWithTimeout:5.0]);
    XCTAssertEqualObjects(status.label, @"G4_PDF_DONE");

    XCTAttachment *screenshot = [XCTAttachment attachmentWithScreenshot:[app screenshot]];
    screenshot.name = @"pdf-images-complete";
    screenshot.lifetime = XCTAttachmentLifetimeKeepAlways;
    [self addAttachment:screenshot];
}

@end
