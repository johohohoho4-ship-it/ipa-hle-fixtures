#import "ViewControllers.h"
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
}
@end
