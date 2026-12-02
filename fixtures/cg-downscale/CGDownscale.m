#import "CGDownscale.h"
#import <UIKit/UIKit.h>
#include <stdio.h>
#include <string.h>

// G2: how CoreGraphics resamples an image drawn smaller than its pixels. Sources are opaque black
// with one bright pixel (an impulse), so every printed destination pixel is that pixel's weight;
// a 30x30 RGB stripe image repeats the images fixture's IMG_3X_PIX ctx1 case. Lines:
//   CD_PIX <case> x=<x> y=<y> rgba=<r>,<g>,<b>,<a>   (destination pixels that are not black)

static CGImageRef CDImage(int w, int h, int x, int y, int value, int stripes) {
    static unsigned char px[64 * 64 * 4];
    memset(px, 0, sizeof px);
    for (int i = 0; i < w * h; i++) {
        unsigned char *p = px + 4 * i;
        p[0] = p[1] = p[2] = stripes ? 255 : 0;
        p[3] = 255;
    }
    if (stripes) {                                       // rows 12..14: red, green, blue at x 12, 13, 14
        for (int row = 12; row <= 14; row++) {
            for (int c = 0; c < 3; c++) {
                unsigned char *p = px + 4 * (row * w + 12 + c);
                p[0] = c == 0 ? 255 : 0;
                p[1] = c == 1 ? 255 : 0;
                p[2] = c == 2 ? 255 : 0;
            }
        }
    } else {
        unsigned char *p = px + 4 * (y * w + x);
        p[0] = p[1] = p[2] = (unsigned char)value;
    }
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(px, w, h, 8, w * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    return image;
}

// Draws the image into a w x h bitmap at quality (-1: not set) and prints the non-black pixels;
// stripes print the 3x3 pixels around (4, 4) whatever their color.
static void CDDraw(const char *tag, CGImageRef image, int w, int h, int quality, int stripes) {
    static unsigned char px[16 * 16 * 4];
    memset(px, 0, sizeof px);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(px, w, h, 8, w * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (quality >= 0) {
        CGContextSetInterpolationQuality(context, (CGInterpolationQuality)quality);
    }
    CGContextDrawImage(context, CGRectMake(0, 0, w, h), image);
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            unsigned char *p = px + 4 * (y * w + x);
            int shown = stripes ? (x >= 3 && x <= 5 && y >= 3 && y <= 5) : (p[0] || p[1] || p[2]);
            if (shown) {
                printf("CD_PIX %s x=%d y=%d rgba=%d,%d,%d,%d\n", tag, x, y, p[0], p[1], p[2], p[3]);
            }
        }
    }
    CGContextRelease(context);
    CGColorSpaceRelease(space);
}

// As the images fixture's ctx1: UIImage drawInRect: in a 1x opaque UIKit image context, then read back 1:1.
static void CDDrawUIKit(const char *tag, CGImageRef image, int w, int h, int stripes) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(w, h), YES, 1.0);
    [[UIImage imageWithCGImage:image] drawInRect:CGRectMake(0, 0, w, h)];
    UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CDDraw(tag, result.CGImage, w, h, -1, stripes);
}

void CDMeasure(void) {
    printf("CD_START\n");
    char tag[64];
    // 30 -> 10 (the 3x -> 1x case): the three horizontal phases and two vertical ones
    const int impulses[][2] = {{12, 13}, {13, 13}, {14, 13}, {13, 12}, {13, 14}};
    for (int i = 0; i < 5; i++) {
        CGImageRef image = CDImage(30, 30, impulses[i][0], impulses[i][1], 255, 0);
        snprintf(tag, sizeof tag, "ui3 src=%d,%d", impulses[i][0], impulses[i][1]);
        CDDrawUIKit(tag, image, 10, 10, 0);
        snprintf(tag, sizeof tag, "cg3 src=%d,%d", impulses[i][0], impulses[i][1]);
        CDDraw(tag, image, 10, 10, -1, 0);
        CGImageRelease(image);
    }
    // the interpolation qualities on the horizontal phases: none 1, low 2, high 3, medium 4
    for (int quality = 1; quality <= 4; quality++) {
        for (int x = 12; x <= 14; x++) {
            CGImageRef image = CDImage(30, 30, x, 13, 255, 0);
            snprintf(tag, sizeof tag, "cg3q%d src=%d,13", quality, x);
            CDDraw(tag, image, 10, 10, quality, 0);
            CGImageRelease(image);
        }
    }
    // linearity: half the impulse
    CGImageRef half = CDImage(30, 30, 13, 13, 128, 0);
    CDDrawUIKit("ui3 src=13,13 value=128", half, 10, 10, 0);
    CGImageRelease(half);
    // 20 -> 10 and 15 -> 10
    for (int x = 8; x <= 9; x++) {
        CGImageRef image = CDImage(20, 20, x, 9, 255, 0);
        snprintf(tag, sizeof tag, "ui2 src=%d,9", x);
        CDDrawUIKit(tag, image, 10, 10, 0);
        CGImageRelease(image);
    }
    for (int x = 6; x <= 8; x++) {
        CGImageRef image = CDImage(15, 15, x, 7, 255, 0);
        snprintf(tag, sizeof tag, "ui15 src=%d,7", x);
        CDDrawUIKit(tag, image, 10, 10, 0);
        CGImageRelease(image);
    }
    // the images fixture's stripes, 30 -> 10
    CGImageRef stripes = CDImage(30, 30, 0, 0, 0, 1);
    CDDrawUIKit("ui3 stripes", stripes, 10, 10, 1);
    CDDraw("cg3 stripes", stripes, 10, 10, -1, 1);
    CGImageRelease(stripes);
    printf("CD_DONE\n");
}
