#import "ViewControllers.h"
#import <ImageIO/ImageIO.h>
#include <stdio.h>

static void Describe(const char *what, UIImage *image) {
    if (!image) {
        printf("IMG %s nil=1\n", what);
        return;
    }
    printf("IMG %s size=%gx%g scale=%g pixels=%zux%zu orient=%d mode=%d\n", what, image.size.width, image.size.height,
           image.scale, CGImageGetWidth(image.CGImage), CGImageGetHeight(image.CGImage), (int)image.imageOrientation,
           (int)image.renderingMode);
}

static UIImageView *Cell(UIView *parent, UIImage *image, UIViewContentMode mode, CGRect frame, NSString *identifier) {
    UIImageView *view = [[UIImageView alloc] initWithFrame:frame];
    view.contentMode = mode;
    view.clipsToBounds = YES;
    view.backgroundColor = [UIColor colorWithWhite:0.88 alpha:1.0];
    view.image = image;
    view.accessibilityIdentifier = identifier;
    [parent addSubview:view];
    return view;
}


static UIImage *NinePatchSource(void) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(8, 8), YES, 1.0);
    UIColor *red = [UIColor colorWithRed:1 green:0 blue:0 alpha:1];
    UIColor *green = [UIColor colorWithRed:0 green:1 blue:0 alpha:1];
    UIColor *blue = [UIColor colorWithRed:0 green:0 blue:1 alpha:1];
    UIColor *yellow = [UIColor colorWithRed:1 green:1 blue:0 alpha:1];
    UIColor *magenta = [UIColor colorWithRed:1 green:0 blue:1 alpha:1];
    UIColor *cyan = [UIColor colorWithRed:0 green:1 blue:1 alpha:1];
    UIColor *orange = [UIColor colorWithRed:1 green:0.5 blue:0 alpha:1];
    UIColor *purple = [UIColor colorWithRed:0.5 green:0 blue:1 alpha:1];
    UIColor *black = [UIColor blackColor];
    UIColor *white = [UIColor whiteColor];
    [red setFill];    UIRectFill(CGRectMake(0, 0, 2, 2));
    [green setFill];  UIRectFill(CGRectMake(6, 0, 2, 2));
    [blue setFill];   UIRectFill(CGRectMake(0, 6, 2, 2));
    [yellow setFill]; UIRectFill(CGRectMake(6, 6, 2, 2));
    [magenta setFill]; UIRectFill(CGRectMake(2, 0, 4, 2));
    [cyan setFill];    UIRectFill(CGRectMake(2, 6, 4, 2));
    [orange setFill];  UIRectFill(CGRectMake(0, 2, 2, 4));
    [purple setFill];  UIRectFill(CGRectMake(6, 2, 2, 4));
    [black setFill];   UIRectFill(CGRectMake(2, 2, 2, 2));
    [white setFill];   UIRectFill(CGRectMake(4, 2, 2, 2));
    [white setFill];   UIRectFill(CGRectMake(2, 4, 2, 2));
    [black setFill];   UIRectFill(CGRectMake(4, 4, 2, 2));
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

static void DescribeResizable(const char *what, UIImage *image) {
    UIEdgeInsets insets = image.capInsets;
    printf("IMG_RES %s size=%gx%g scale=%g pixels=%zux%zu caps=%.3f,%.3f,%.3f,%.3f mode=%d leftCap=%ld topCap=%ld\n",
           what, image.size.width, image.size.height, image.scale,
           CGImageGetWidth(image.CGImage), CGImageGetHeight(image.CGImage),
           insets.top, insets.left, insets.bottom, insets.right, (int)image.resizingMode,
           (long)image.leftCapWidth, (long)image.topCapHeight);
}

static void SampleResizable(const char *name, UIImage *image, CGFloat width, CGFloat height) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(width, height), YES, 1.0);
    [image drawInRect:CGRectMake(0, 0, width, height)];
    UIImage *rendered = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    size_t w = (size_t)width, h = (size_t)height;
    static unsigned char pixels[24 * 24 * 4];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixels, w, h, 8, w * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (!context) {
        printf("IMG_RPIX %s unavailable=1\n", name);
        CGColorSpaceRelease(space);
        return;
    }
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), rendered.CGImage);
    int points[][2] = {{1,1},{22,1},{1,22},{22,22},{12,1},{12,22},{1,12},{22,12},
                       {8,8},{10,8},{12,8},{14,8},{16,8},{8,12},{12,12},{16,12}};
    for (size_t i = 0; i < sizeof(points) / sizeof(points[0]); i++) {
        int x = points[i][0], y = points[i][1];
        unsigned char *p = pixels + ((size_t)y * w + (size_t)x) * 4;
        printf("IMG_RPIX %s x=%d y=%d rgba=%d,%d,%d,%d\n", name, x, y, p[0], p[1], p[2], p[3]);
    }
    CGContextRelease(context);
    CGColorSpaceRelease(space);
}

static void SampleCGImagePixels(const char *tag, CGImageRef cg, const int pts[][2], size_t count) {
    if (!cg) {
        printf("%s nil=1\n", tag);
        return;
    }
    size_t w = CGImageGetWidth(cg), h = CGImageGetHeight(cg);
    if (w == 0 || h == 0 || w > 64 || h > 64) {
        printf("%s invalid=%zux%zu\n", tag, w, h);
        return;
    }
    static unsigned char pixels[64 * 64 * 4];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixels, w, h, 8, w * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (!context) {
        printf("%s unavailable=1\n", tag);
        CGColorSpaceRelease(space);
        return;
    }
    CGContextDrawImage(context, CGRectMake(0, 0, (CGFloat)w, (CGFloat)h), cg);
    for (size_t i = 0; i < count; i++) {
        int x = pts[i][0], y = pts[i][1];
        if (x < 0 || y < 0 || (size_t)x >= w || (size_t)y >= h) {
            printf("%s x=%d y=%d oob=1\n", tag, x, y);
            continue;
        }
        unsigned char *p = pixels + ((size_t)y * w + (size_t)x) * 4;
        printf("%s x=%d y=%d rgba=%d,%d,%d,%d\n", tag, x, y, p[0], p[1], p[2], p[3]);
    }
    CGContextRelease(context);
    CGColorSpaceRelease(space);
}

static UIImage *ProbeAnimatedSource(const char *tag, NSData *data, NSURL *url, NSString *dictKey) {
    CGImageSourceRef src = data
        ? CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL)
        : CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    size_t count = src ? CGImageSourceGetCount(src) : 0;
    CFStringRef uti = src ? CGImageSourceGetType(src) : NULL;
    const char *utiStr = uti ? [(__bridge NSString *)uti UTF8String] : "(null)";
    CFDictionaryRef rawProps = src ? CGImageSourceCopyProperties(src, NULL) : NULL;
    NSDictionary *props = (__bridge NSDictionary *)rawProps;
    NSDictionary *fmtProps = [props objectForKey:dictKey];
    NSNumber *loopNum = [fmtProps objectForKey:@"LoopCount"];
    printf("IMG_SRC %s count=%zu type=%s loop=%ld\n",
           tag, count, utiStr, loopNum ? (long)[loopNum integerValue] : -1L);
    if (rawProps) {
        CFRelease(rawProps);
    }
    NSMutableArray<UIImage *> *frames = [NSMutableArray array];
    double total = 0.0;
    const int fpts[][2] = {{1, 1}, {6, 6}};
    for (size_t i = 0; i < count; i++) {
        CFDictionaryRef rawFrameProps = CGImageSourceCopyPropertiesAtIndex(src, i, NULL);
        NSDictionary *fprops = (__bridge NSDictionary *)rawFrameProps;
        NSNumber *pw = [fprops objectForKey:@"PixelWidth"];
        NSNumber *ph = [fprops objectForKey:@"PixelHeight"];
        NSDictionary *ffmt = [fprops objectForKey:dictKey];
        NSNumber *delayNum = [ffmt objectForKey:@"DelayTime"];
        NSNumber *unclampedNum = [ffmt objectForKey:@"UnclampedDelayTime"];
        double d = unclampedNum ? [unclampedNum doubleValue] : (delayNum ? [delayNum doubleValue] : 0.1);
        total += d;
        CGImageRef cg = CGImageSourceCreateImageAtIndex(src, i, NULL);
        printf("IMG_FRAME %s idx=%zu w=%ld h=%ld delay=%.3f unclamped=%.3f cg=%zux%zu\n",
               tag, i, pw ? (long)[pw integerValue] : -1L, ph ? (long)[ph integerValue] : -1L,
               delayNum ? [delayNum doubleValue] : -1.0,
               unclampedNum ? [unclampedNum doubleValue] : -1.0,
               cg ? CGImageGetWidth(cg) : 0, cg ? CGImageGetHeight(cg) : 0);
        if (cg) {
            char ftag[96];
            snprintf(ftag, sizeof(ftag), "IMG_FPIX %s idx=%zu", tag, i);
            SampleCGImagePixels(ftag, cg, fpts, 2);
            [frames addObject:[UIImage imageWithCGImage:cg scale:1.0 orientation:UIImageOrientationUp]];
            CGImageRelease(cg);
        }
        if (rawFrameProps) {
            CFRelease(rawFrameProps);
        }
    }
    if (src) {
        CFRelease(src);
    }
    UIImage *anim = [UIImage animatedImageWithImages:frames duration:total];
    printf("IMG_SRC_ANIM %s frames=%lu duration=%.3f size=%gx%g\n",
           tag, (unsigned long)anim.images.count, anim.duration,
           anim.size.width, anim.size.height);
    return anim;
}

@implementation ImagesViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    self.view.accessibilityIdentifier = @"images.root";
    NSBundle *bundle = NSBundle.mainBundle;

    UIImage *badge = [UIImage imageNamed:@"badge"];
    UIImage *halves = [UIImage imageNamed:@"halves"];
    UIImage *photo = [UIImage imageNamed:@"photo.jpg"];
    UIImage *frames = [UIImage imageNamed:@"frames.gif"];
    UIImage *pic = [UIImage imageNamed:@"pic.heic"];
    UIImage *glyph = [UIImage imageNamed:@"glyph"];
    Describe("named badge", badge);
    Describe("named badge@2x", [UIImage imageNamed:@"badge@2x"]);
    Describe("named badge@3x", [UIImage imageNamed:@"badge@3x"]);
    Describe("named badge@2x.png", [UIImage imageNamed:@"badge@2x.png"]);
    Describe("named badge@3x.png", [UIImage imageNamed:@"badge@3x.png"]);
    Describe("named halves", halves);
    Describe("named photo", [UIImage imageNamed:@"photo"]);
    Describe("named photo.jpg", photo);
    Describe("named frames.gif", frames);
    Describe("named pic.heic", pic);
    Describe("named glyph", glyph);
    Describe("named nothere", [UIImage imageNamed:@"nothere"]);
    printf("IMG same object=%d\n", [UIImage imageNamed:@"badge"] == badge);

    Describe("file badge@2x", [UIImage imageWithContentsOfFile:[bundle pathForResource:@"badge@2x" ofType:@"png"]]);
    Describe("file photo", [UIImage imageWithContentsOfFile:[bundle pathForResource:@"photo" ofType:@"jpg"]]);
    Describe("file missing", [UIImage imageWithContentsOfFile:@"/nonexistent/none.png"]);
    NSData *data = [NSData dataWithContentsOfFile:[bundle pathForResource:@"halves" ofType:@"png"]];
    Describe("data halves", [UIImage imageWithData:data]);
    Describe("data halves scale2", [UIImage imageWithData:data scale:2.0]);
    Describe("data init", [[UIImage alloc] initWithData:data]);
    Describe("data garbage", [UIImage imageWithData:[NSData dataWithBytes:"junk" length:4]]);
    UIImage *template = [glyph imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    Describe("glyph template", template);
    printf("IMG original mode=%d\n", (int)glyph.renderingMode);

    UIImageView *probe = [[UIImageView alloc] initWithImage:badge];
    printf("IMG initWithImage frame=%gx%g mode=%d same=%d\n", probe.frame.size.width, probe.frame.size.height,
           (int)probe.contentMode, probe.image == badge);

    CGRect cell = CGRectMake(0, 0, 110, 64);
    CGFloat x0 = 20, x1 = 150, y = 120, dy = 76;
    Cell(self.view, photo, UIViewContentModeScaleToFill, CGRectOffset(cell, x0, y), @"images.fill");
    Cell(self.view, photo, UIViewContentModeScaleAspectFit, CGRectOffset(cell, x1, y), @"images.fit");
    Cell(self.view, photo, UIViewContentModeScaleAspectFill, CGRectOffset(cell, x0, y + dy), @"images.aspectfill");
    Cell(self.view, halves, UIViewContentModeCenter, CGRectOffset(cell, x1, y + dy), @"images.center");
    Cell(self.view, halves, UIViewContentModeTopLeft, CGRectOffset(cell, x0, y + 2 * dy), @"images.topleft");
    Cell(self.view, halves, UIViewContentModeBottomRight, CGRectOffset(cell, x1, y + 2 * dy), @"images.bottomright");
    UIImageView *tinted = Cell(self.view, template, UIViewContentModeCenter, CGRectOffset(cell, x0, y + 3 * dy), @"images.template");
    tinted.tintColor = [UIColor colorWithRed:0.9 green:0.2 blue:0.1 alpha:1.0];
    Cell(self.view, glyph, UIViewContentModeCenter, CGRectOffset(cell, x1, y + 3 * dy), @"images.original");
    Cell(self.view, frames, UIViewContentModeScaleToFill, CGRectOffset(cell, x0, y + 4 * dy), @"images.gif");
    Cell(self.view, pic, UIViewContentModeScaleAspectFit, CGRectOffset(cell, x1, y + 4 * dy), @"images.heic");
    Cell(self.view, badge, UIViewContentModeCenter, CGRectOffset(cell, x0, y + 5 * dy), @"images.badge");

    UIImage *nine = NinePatchSource();
    Describe("ninepatch source", nine);
    UIImage *tile = [nine resizableImageWithCapInsets:UIEdgeInsetsMake(2, 2, 2, 2)];
    UIImage *stretch = [nine resizableImageWithCapInsets:UIEdgeInsetsMake(2, 2, 2, 2)
                                             resizingMode:UIImageResizingModeStretch];
    UIImage *legacy = [nine stretchableImageWithLeftCapWidth:2 topCapHeight:2];
    DescribeResizable("tile", tile);
    DescribeResizable("stretch", stretch);
    DescribeResizable("legacy", legacy);
    SampleResizable("tile", tile, 24, 24);
    SampleResizable("stretch", stretch, 24, 24);

    UIImage *animated = [UIImage animatedImageWithImages:@[badge, halves, glyph] duration:0.30];
    printf("IMG_ANIM image frames=%lu duration=%.3f size=%gx%g\n",
           (unsigned long)animated.images.count, animated.duration,
           animated.size.width, animated.size.height);
    UIImageView *animatedView = Cell(self.view, badge, UIViewContentModeCenter,
                                     CGRectOffset(cell, x1, y + 5 * dy), @"images.animated");
    animatedView.animationImages = @[badge, halves, glyph];
    animatedView.animationDuration = 0.30;
    animatedView.animationRepeatCount = 2;
    printf("IMG_ANIM view frames=%lu duration=%.3f repeat=%ld before=%d\n",
           (unsigned long)animatedView.animationImages.count, animatedView.animationDuration,
           (long)animatedView.animationRepeatCount, animatedView.isAnimating);
    [animatedView startAnimating];
    printf("IMG_ANIM view start running=%d\n", animatedView.isAnimating);
    [animatedView stopAnimating];
    printf("IMG_ANIM view stop running=%d\n", animatedView.isAnimating);

    // G4: 3x image scaling vs framebuffer resolution
    UIImage *scale3x = [UIImage imageNamed:@"scale3x"];
    Describe("3x named scale3x", scale3x);
    NSString *s3PlainPath = [bundle pathForResource:@"scale3x" ofType:@"png"];
    NSString *s3At3xPath = [bundle pathForResource:@"scale3x@3x" ofType:@"png"];
    UIImage *s3FilePlain = [UIImage imageWithContentsOfFile:s3PlainPath];
    UIImage *s3File3x = [UIImage imageWithContentsOfFile:s3At3xPath];
    Describe("3x file plain", s3FilePlain);
    Describe("3x file @3x", s3File3x);
    const int p11[][2] = {{1, 1}};
    SampleCGImagePixels("IMG_3X_PIX file_plain", s3FilePlain.CGImage, p11, 1);
    NSData *s3Data = [NSData dataWithContentsOfFile:s3At3xPath];
    Describe("3x data scale3", [UIImage imageWithData:s3Data scale:3.0]);
    Describe("3x init scale3", [[UIImage alloc] initWithData:s3Data scale:3.0]);
    Describe("3x data scale0", [UIImage imageWithData:s3Data scale:0.0]);
    Describe("3x halves scale3", [UIImage imageWithData:data scale:3.0]);
    Describe("3x from cgimage", [UIImage imageWithCGImage:scale3x.CGImage scale:3.0 orientation:UIImageOrientationUp]);
    UIImage *anim3x = [UIImage animatedImageNamed:@"anim3x" duration:0.40];
    UIImage *anim3xFirst = anim3x.images.count > 0 ? [anim3x.images objectAtIndex:0] : nil;
    printf("IMG_3X anim3x frames=%lu duration=%.3f size=%gx%g scale=%g first=%zux%zu\n",
           (unsigned long)anim3x.images.count, anim3x.duration,
           anim3x.size.width, anim3x.size.height, anim3x.scale,
           anim3xFirst.CGImage ? CGImageGetWidth(anim3xFirst.CGImage) : 0,
           anim3xFirst.CGImage ? CGImageGetHeight(anim3xFirst.CGImage) : 0);

    const int ctx3Pts[][2] = {{2, 2}, {12, 13}, {13, 13}, {14, 13}, {27, 27}};
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(10, 10), YES, 3.0);
    [scale3x drawInRect:CGRectMake(0, 0, 10, 10)];
    UIImage *r3 = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    Describe("3x ctx3", r3);
    SampleCGImagePixels("IMG_3X_PIX ctx3", r3.CGImage, ctx3Pts, 5);

    const int ctx0Pts[][2] = {{12, 13}, {13, 13}, {14, 13}};
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(10, 10), YES, 0.0);
    [scale3x drawInRect:CGRectMake(0, 0, 10, 10)];
    UIImage *r0 = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    Describe("3x ctx0", r0);
    SampleCGImagePixels("IMG_3X_PIX ctx0", r0.CGImage, ctx0Pts, 3);

    const int ctx1Pts[][2] = {{1, 1}, {4, 4}, {8, 8}};
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(10, 10), YES, 1.0);
    [scale3x drawInRect:CGRectMake(0, 0, 10, 10)];
    UIImage *r1 = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    Describe("3x ctx1", r1);
    SampleCGImagePixels("IMG_3X_PIX ctx1", r1.CGImage, ctx1Pts, 3);

    Cell(self.view, scale3x, UIViewContentModeScaleToFill, CGRectMake(20, 590, 30, 30), @"images.scale3x.30pt");
    Cell(self.view, scale3x, UIViewContentModeScaleToFill, CGRectMake(70, 590, 10, 10), @"images.scale3x.10pt");

    // G4: animated GIF and APNG decoding (direct UIImage vs ImageIO CGImageSource)
    NSData *gifData = [NSData dataWithContentsOfFile:[bundle pathForResource:@"frames" ofType:@"gif"]];
    NSString *apngPath = [bundle pathForResource:@"frames" ofType:@"apng"];
    NSData *apngData = [NSData dataWithContentsOfFile:apngPath];
    UIImage *gifFromData = [UIImage imageWithData:gifData];
    UIImage *apngNamed = [UIImage imageNamed:@"frames.apng"];
    UIImage *apngFromData = [UIImage imageWithData:apngData];
    printf("IMG_DIRECT gif_named frames=%lu dur=%.3f size=%gx%g\n",
           (unsigned long)frames.images.count, frames.duration, frames.size.width, frames.size.height);
    printf("IMG_DIRECT gif_data frames=%lu dur=%.3f size=%gx%g\n",
           (unsigned long)gifFromData.images.count, gifFromData.duration, gifFromData.size.width, gifFromData.size.height);
    printf("IMG_DIRECT apng_named nil=%d frames=%lu dur=%.3f size=%gx%g\n",
           apngNamed == nil, (unsigned long)apngNamed.images.count, apngNamed.duration,
           apngNamed.size.width, apngNamed.size.height);
    printf("IMG_DIRECT apng_data nil=%d frames=%lu dur=%.3f size=%gx%g\n",
           apngFromData == nil, (unsigned long)apngFromData.images.count, apngFromData.duration,
           apngFromData.size.width, apngFromData.size.height);

    UIImage *gifAnim = ProbeAnimatedSource("gif_data", gifData, nil, @"{GIF}");
    UIImage *apngAnim = ProbeAnimatedSource("apng_data", apngData, nil, @"{PNG}");
    NSURL *apngURL = [NSURL fileURLWithPath:apngPath];
    CGImageSourceRef urlSrc = CGImageSourceCreateWithURL((__bridge CFURLRef)apngURL, NULL);
    CFStringRef urlUti = urlSrc ? CGImageSourceGetType(urlSrc) : NULL;
    printf("IMG_SRC apng_url count=%zu type=%s\n",
           urlSrc ? CGImageSourceGetCount(urlSrc) : 0,
           urlUti ? [(__bridge NSString *)urlUti UTF8String] : "(null)");
    if (urlSrc) {
        CFRelease(urlSrc);
    }
    CGImageSourceRef badSrc = CGImageSourceCreateWithData(
        (__bridge CFDataRef)[NSData dataWithBytes:"junk" length:4], NULL);
    CGImageRef badImg = badSrc ? CGImageSourceCreateImageAtIndex(badSrc, 0, NULL) : NULL;
    printf("IMG_SRC bad nonnull=%d count=%zu img=%d\n",
           badSrc != NULL, badSrc ? CGImageSourceGetCount(badSrc) : 0, badImg != NULL);
    if (badImg) {
        CGImageRelease(badImg);
    }
    if (badSrc) {
        CFRelease(badSrc);
    }
    Cell(self.view, apngAnim, UIViewContentModeScaleToFill, CGRectMake(150, 590, 60, 60), @"images.apng");
    Cell(self.view, gifAnim, UIViewContentModeScaleToFill, CGRectMake(230, 590, 60, 60), @"images.gifanim");
}
@end
