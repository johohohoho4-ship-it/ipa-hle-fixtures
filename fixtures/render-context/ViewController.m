#import "ViewController.h"
#import <QuartzCore/QuartzCore.h>
#include <stdio.h>

// K1/D5 prerequisites for corpus-2048 after the SpriteKit fix. Only observations:
// mutable collections created with -initWithCapacity:, arc4random_uniform bounds and
// a CALayer rendered into an offscreen image context, sampled as RGBA pixels.
@interface ViewController ()
@property(nonatomic, strong) UILabel *status;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    [self capacityChecks];
    [self randomChecks];
    [self renderChecks];
    [self g1LayerChecks];
    [self g1TextChecks];
    [self g1FractionalChecks];
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(20, 520, 340, 40)];
    status.text = @"RC_DONE";
    status.accessibilityIdentifier = @"rc.status";
    [self.view addSubview:status];
    printf("RC_DONE\n");
}

- (void)capacityChecks {
    NSMutableArray *array = [[NSMutableArray alloc] initWithCapacity:4];
    [array addObject:@"a"];
    [array addObject:@"b"];
    printf("RC_ARRAY count=%lu first=%s\n", (unsigned long)array.count,
           [[array firstObject] UTF8String]);

    NSMutableSet *set = [[NSMutableSet alloc] initWithCapacity:4];
    [set addObject:@"a"];
    [set addObject:@"a"];
    [set addObject:@"b"];
    printf("RC_SET count=%lu contains_b=%d\n", (unsigned long)set.count,
           [set containsObject:@"b"] ? 1 : 0);

    NSMutableDictionary *dictionary = [[NSMutableDictionary alloc] initWithCapacity:4];
    dictionary[@"k"] = @1;
    printf("RC_DICT count=%lu value=%d\n", (unsigned long)dictionary.count,
           [dictionary[@"k"] intValue]);

    NSMutableArray *zero = [[NSMutableArray alloc] initWithCapacity:0];
    printf("RC_ZERO count=%lu\n", (unsigned long)zero.count);
}

- (void)randomChecks {
    const uint32_t bound = 10;
    int maximum = -1;
    int below = 1;
    for (int n = 0; n < 200; n++) {
        uint32_t value = arc4random_uniform(bound);
        if (value >= bound) below = 0;
        if ((int)value > maximum) maximum = (int)value;
    }
    printf("RC_RANDOM bound=10 below=%d max=%d zero=%u one=%u\n", below, maximum,
           arc4random_uniform(0), arc4random_uniform(1));
}

- (void)renderChecks {
    UIView *tree = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    tree.backgroundColor = [UIColor colorWithRed:1 green:0 blue:0 alpha:1];
    tree.layer.cornerRadius = 8;
    UIView *child = [[UIView alloc] initWithFrame:CGRectMake(10, 10, 20, 20)];
    child.backgroundColor = [UIColor colorWithRed:0 green:0 blue:1 alpha:1];
    [tree addSubview:child];

    UIGraphicsBeginImageContextWithOptions(tree.bounds.size, YES, 1.0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    [tree.layer renderInContext:context];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    printf("RC_RENDER size=%.1f,%.1f pixels=%lu\n", image.size.width, image.size.height,
           (unsigned long)(image.CGImage ? CGImageGetWidth(image.CGImage) : 0));

    size_t width = 40, height = 40;
    unsigned char *pixels = calloc(width * height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = CGBitmapContextCreate(pixels, width, height, 8, width * 4, space,
                                                kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(bitmap, CGRectMake(0, 0, width, height), image.CGImage);
    size_t red = (18 * width + 6) * 4, blue = (26 * width + 20) * 4, outside = (1 * width + 1) * 4;
    printf("RC_PIXEL red=%d,%d,%d blue=%d,%d,%d outside=%d,%d,%d\n",
           pixels[red], pixels[red + 1], pixels[red + 2],
           pixels[blue], pixels[blue + 1], pixels[blue + 2],
           pixels[outside], pixels[outside + 1], pixels[outside + 2]);
    CGContextRelease(bitmap);
    CGColorSpaceRelease(space);
    free(pixels);
}

@end

// G1-native additions: +layer subclasses, CATextLayer with foregroundColor=nil,
// and a fractional renderInContext bounds with an offset bounds origin.
@interface RCPlainLayer : CALayer
@end
@implementation RCPlainLayer
@end

@interface RCGradientLayer : CAGradientLayer
@end
@implementation RCGradientLayer
@end

@interface RCShapeLayer : CAShapeLayer
@end
@implementation RCShapeLayer
@end

@interface RCView : UIView
@end
@implementation RCView
+ (Class)layerClass {
    return [RCPlainLayer class];
}
@end

@interface ViewController (G1Native)
- (void)g1LayerChecks;
- (void)g1TextChecks;
- (void)g1FractionalChecks;
@end

@implementation ViewController (G1Native)

- (void)g1LayerChecks {
    RCPlainLayer *plain = [RCPlainLayer layer];
    RCGradientLayer *gradient = [RCGradientLayer layer];
    RCShapeLayer *shape = [RCShapeLayer layer];
    RCView *view = [[RCView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
    printf("RC_LAYER plain=%s gradient=%s shape=%s view=%s base=%s new=%s\n",
           object_getClassName(plain), object_getClassName(gradient), object_getClassName(shape),
           object_getClassName(view.layer), object_getClassName([CALayer layer]),
           object_getClassName([[RCPlainLayer alloc] init]));
}

- (void)g1TextChecks {
    CATextLayer *text = [CATextLayer layer];
    text.frame = CGRectMake(0, 0, 64, 48);
    text.string = @"A";
    text.fontSize = 36;
    text.foregroundColor = nil;
    printf("RC_TEXT nil=%d string=%s fontSize=%.1f\n", text.foregroundColor == NULL,
           [(NSString *)text.string UTF8String], text.fontSize);

    UIGraphicsBeginImageContextWithOptions(CGSizeMake(64, 48), YES, 1.0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetRGBFillColor(context, 1, 1, 1, 1);
    CGContextFillRect(context, CGRectMake(0, 0, 64, 48));
    [text renderInContext:context];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    size_t width = 64, height = 48;
    unsigned char *pixels = calloc(width * height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = CGBitmapContextCreate(pixels, width, height, 8, width * 4, space,
                                                kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(bitmap, CGRectMake(0, 0, width, height), image.CGImage);
    size_t center = (24 * width + 32) * 4;
    size_t ink = 0;
    for (size_t y = 8; y < 40; y++) {
        for (size_t x = 8; x < 56; x++) {
            size_t at = (y * width + x) * 4;
            if (pixels[at] < 250 || pixels[at + 1] < 250 || pixels[at + 2] < 250) ink++;
        }
    }
    printf("RC_TEXT_PIXEL center=%d,%d,%d ink=%lu\n", pixels[center], pixels[center + 1], pixels[center + 2],
           (unsigned long)ink);
    CGContextRelease(bitmap);
    CGColorSpaceRelease(space);
    free(pixels);
}

- (void)g1FractionalChecks {
    UIView *tree = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40.5, 40.5)];
    tree.backgroundColor = [UIColor colorWithRed:1 green:0 blue:0 alpha:1];
    tree.layer.cornerRadius = 8;
    tree.layer.bounds = CGRectMake(0.5, 0.25, 40.5, 40.5);
    UIView *child = [[UIView alloc] initWithFrame:CGRectMake(10.25, 10.25, 20, 20)];
    child.backgroundColor = [UIColor colorWithRed:0 green:0 blue:1 alpha:1];
    [tree addSubview:child];

    CGSize size = CGSizeMake(ceil(40.5), ceil(40.5));
    UIGraphicsBeginImageContextWithOptions(size, YES, 1.0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    [tree.layer renderInContext:context];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    printf("RC_FRAC bounds=%.1f,%.1f,%.1f,%.1f image=%.1f,%.1f pixels=%lu\n",
           tree.layer.bounds.origin.x, tree.layer.bounds.origin.y, tree.layer.bounds.size.width,
           tree.layer.bounds.size.height, image.size.width, image.size.height,
           (unsigned long)(image.CGImage ? CGImageGetWidth(image.CGImage) : 0));

    size_t width = 41, height = 41;
    unsigned char *pixels = calloc(width * height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = CGBitmapContextCreate(pixels, width, height, 8, width * 4, space,
                                                kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(bitmap, CGRectMake(0, 0, width, height), image.CGImage);
    size_t points[5] = {20, 20 * width, 20 * width + 40, 40 * width + 20, 20 * width + 20};
    printf("RC_FRAC_PIXEL edges_center");
    for (int i = 0; i < 5; i++) {
        size_t at = points[i] * 4;
        printf(" %d,%d,%d", pixels[at], pixels[at + 1], pixels[at + 2]);
    }
    printf("\n");
    CGContextRelease(bitmap);
    CGColorSpaceRelease(space);
    free(pixels);
}

@end
