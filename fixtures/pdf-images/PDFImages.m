#import "PDFImages.h"
#include <stdio.h>

static void Describe(const char *source, UIImage *image) {
    if (!image) {
        printf("G4_PDF %s=nil\n", source);
        return;
    }
    printf("G4_PDF %s=%.1fx%.1f scale=%.1f\n", source,
           image.size.width, image.size.height, image.scale);
}

UIImage *G4MeasurePDFImages(void) {
    NSString *path = [[NSBundle mainBundle] pathForResource:@"vector-probe" ofType:@"pdf"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    Describe("loose_path", [UIImage imageWithContentsOfFile:path]);
    Describe("loose_data", [UIImage imageWithData:data]);
    Describe("loose_name", [UIImage imageNamed:@"vector-probe.pdf"]);
    UIImage *asset = [UIImage imageNamed:@"ProbeVector"];
    Describe("catalog", asset);
    return asset;
}
