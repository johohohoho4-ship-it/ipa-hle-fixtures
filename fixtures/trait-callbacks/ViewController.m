#import "ViewController.h"
#import <QuartzCore/QuartzCore.h>
#include <stdio.h>
#include <stdlib.h>

static BOOL gLoggingEnabled = NO;
static NSInteger gCallbackCount = 0;
static NSInteger gTintProviderCalls = 0;
static NSInteger gPlainTintCalls = 0;
static NSInteger gChainProviderCalls = 0;

static void logTraitCallback(const char *who,
                             UITraitCollection *current,
                             UITraitCollection *previous) {
    if (!gLoggingEnabled) {
        return;
    }
    gCallbackCount += 1;
    NSInteger prevStyle = previous ? previous.userInterfaceStyle : -1;
    NSInteger curStyle = current.userInterfaceStyle;
    BOOL diffColor = [current hasDifferentColorAppearanceComparedToTraitCollection:previous];
    NSInteger threadStyle = UITraitCollection.currentTraitCollection.userInterfaceStyle;
    printf("TCB_CB who=%s prev=%ld cur=%ld diffColor=%d threadStyle=%ld\n",
           who, (long)prevStyle, (long)curStyle, diffColor ? 1 : 0, (long)threadStyle);
}

@interface TCBProbeView : UIView
@property (nonatomic, copy) NSString *probeTag;
@property (nonatomic, strong) UIColor *dynamicBorderColor;
@end

@implementation TCBProbeView

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    logTraitCallback(self.probeTag.UTF8String ?: "view", self.traitCollection, previousTraitCollection);
    if (gLoggingEnabled && self.dynamicBorderColor != nil) {
        CGColorRef cg = self.dynamicBorderColor.CGColor;
        self.layer.borderColor = cg;
        size_t count = cg ? CGColorGetNumberOfComponents(cg) : 0;
        const CGFloat *c = cg ? CGColorGetComponents(cg) : NULL;
        if (c != NULL && count >= 4) {
            printf("TCB_BORDER who=%s rgba=%.3f,%.3f,%.3f,%.3f\n",
                   self.probeTag.UTF8String ?: "view", c[0], c[1], c[2], c[3]);
        }
    }
}
#pragma clang diagnostic pop

@end

@interface TCBChildViewController : UIViewController
@property (nonatomic, copy) NSString *probeTag;
@end

@implementation TCBChildViewController

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    logTraitCallback(self.probeTag.UTF8String ?: "childVC", self.traitCollection, previousTraitCollection);
}
#pragma clang diagnostic pop

@end

static UIColor *makeProviderChain(NSInteger length) {
    UIColor *current = [UIColor colorWithRed:0.25 green:0.50 blue:0.75 alpha:1.0];
    for (NSInteger i = 0; i < length; i++) {
        UIColor *next = current;
        current = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
            (void)traits;
            gChainProviderCalls += 1;
            return next;
        }];
    }
    return current;
}

static UIImage *makeTemplateAlphaImage(void) {
    size_t w = 24, h = 24;
    unsigned char *buf = calloc(w * h * 4, 1);
    for (size_t y = 4; y < 20; y++) {
        for (size_t x = 4; x < 20; x++) {
            size_t o = (y * w + x) * 4;
            buf[o] = 20;
            buf[o + 1] = 40;
            buf[o + 2] = 60;
            buf[o + 3] = 127;
        }
    }
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef bmp = CGBitmapContextCreate(buf, w, h, 8, w * 4, cs, kCGImageAlphaPremultipliedLast);
    CGImageRef cgImg = CGBitmapContextCreateImage(bmp);
    UIImage *img = [[UIImage imageWithCGImage:cgImg] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    CGImageRelease(cgImg);
    CGContextRelease(bmp);
    CGColorSpaceRelease(cs);
    free(buf);
    return img;
}

static void logTintedViewPixels(const char *tag, const char *phase, UIImageView *view) {
    size_t w = (size_t)view.bounds.size.width;
    size_t h = (size_t)view.bounds.size.height;
    if (w == 0 || h == 0) {
        return;
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIGraphicsBeginImageContextWithOptions(view.bounds.size, NO, 1.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [view.layer renderInContext:ctx];
    UIImage *snap = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
#pragma clang diagnostic pop

    unsigned char *pixels = calloc(w * h * 4, 1);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef bmp = CGBitmapContextCreate(pixels, w, h, 8, w * 4, cs, kCGImageAlphaPremultipliedLast);
    if (snap != nil && snap.CGImage != NULL) {
        CGContextDrawImage(bmp, CGRectMake(0, 0, w, h), snap.CGImage);
    }
    size_t centerOff = ((h / 2) * w + (w / 2)) * 4;
    size_t peakOff = 0;
    int peakAlpha = 0;
    NSInteger visibleCount = 0;
    for (size_t i = 0; i < w * h; i++) {
        size_t off = i * 4;
        int a = pixels[off + 3];
        if (a > 0) {
            visibleCount += 1;
            if (a > peakAlpha) {
                peakAlpha = a;
                peakOff = off;
            }
        }
    }
    printf("TCB_TINT_PX who=%s phase=%s center=%d,%d,%d,%d peak=%d,%d,%d,%d vis=%ld cornerA=%d\n",
           tag, phase,
           pixels[centerOff], pixels[centerOff + 1], pixels[centerOff + 2], pixels[centerOff + 3],
           peakAlpha > 0 ? pixels[peakOff] : 0,
           peakAlpha > 0 ? pixels[peakOff + 1] : 0,
           peakAlpha > 0 ? pixels[peakOff + 2] : 0,
           peakAlpha,
           (long)visibleCount,
           pixels[3]);
    CGContextRelease(bmp);
    CGColorSpaceRelease(cs);
    free(pixels);
}

static void logLoadedChildState(const char *state,
                                UIViewController *parent,
                                UIViewController *child,
                                UIView *childView,
                                UITraitCollection *expectedOverride) {
    UITraitCollection *stored = [parent overrideTraitCollectionForChildViewController:child];
    printf("TCB_CHILD state=%s loaded=%d attached=%d vcStyle=%ld vcH=%ld vcCat=%s viewStyle=%ld viewH=%ld storedEq=%d cb=%ld\n",
           state,
           child.isViewLoaded ? 1 : 0,
           childView.superview != nil ? 1 : 0,
           (long)child.traitCollection.userInterfaceStyle,
           (long)child.traitCollection.horizontalSizeClass,
           child.traitCollection.preferredContentSizeCategory.UTF8String ?: "",
           (long)childView.traitCollection.userInterfaceStyle,
           (long)childView.traitCollection.horizontalSizeClass,
           [stored isEqual:expectedOverride] ? 1 : 0,
           (long)gCallbackCount);
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *chain9Label;
@property (nonatomic, strong) TCBProbeView *childView;
@property (nonatomic, strong) TCBProbeView *insulatedView;
@property (nonatomic, strong) TCBChildViewController *childVC;
@property (nonatomic, strong) TCBChildViewController *unloadedVC;
@property (nonatomic, strong) UIImageView *symbolTintView;
@property (nonatomic, strong) UIImageView *templateTintView;
@property (nonatomic, strong) UIView *plainTintView;
@property (nonatomic, assign) BOOL didRunStartupPhases;
@property (nonatomic, assign) NSInteger toggleStep;
- (void)logProviderAndTraitProfiles;
- (void)runLoadedUnattachedAndDetachProbes;
- (void)markStartupReady;
- (void)toggleAppearance;
- (void)finishToggle;
- (void)probeChainNine;
@end

@implementation ViewController

- (void)loadView {
    TCBProbeView *root = [[TCBProbeView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    root.probeTag = @"rootView";
    self.view = root;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UIColor *dynamicCard = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        if (traits.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return [UIColor colorWithRed:0.90 green:0.20 blue:0.10 alpha:1.0];
        }
        return [UIColor colorWithRed:0.10 green:0.20 blue:0.90 alpha:1.0];
    }];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 100, 350, 44)];
    title.accessibilityIdentifier = @"tcb.title";
    title.text = @"Trait Callbacks Fixture";
    title.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    title.textColor = UIColor.labelColor;
    [self.view addSubview:title];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 160, 350, 40)];
    self.statusLabel.accessibilityIdentifier = @"tcb.status";
    self.statusLabel.text = @"Style: Booting";
    self.statusLabel.textColor = UIColor.secondaryLabelColor;
    [self.view addSubview:self.statusLabel];

    UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
    toggle.frame = CGRectMake(20, 220, 260, 48);
    toggle.accessibilityIdentifier = @"tcb.toggle";
    [toggle setTitle:@"Stil umschalten" forState:UIControlStateNormal];
    [toggle addTarget:self action:@selector(toggleAppearance) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:toggle];

    self.childView = [[TCBProbeView alloc] initWithFrame:CGRectMake(20, 290, 160, 80)];
    self.childView.probeTag = @"childView";
    self.childView.backgroundColor = dynamicCard;
    self.childView.dynamicBorderColor = dynamicCard;
    self.childView.layer.borderWidth = 2.0;
    [self.view addSubview:self.childView];

    self.insulatedView = [[TCBProbeView alloc] initWithFrame:CGRectMake(200, 290, 160, 80)];
    self.insulatedView.probeTag = @"insulatedView";
    self.insulatedView.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    self.insulatedView.backgroundColor = UIColor.secondarySystemBackgroundColor;
    [self.view addSubview:self.insulatedView];

    self.childVC = [[TCBChildViewController alloc] init];
    self.childVC.probeTag = @"childVC";
    TCBProbeView *childVCView = [[TCBProbeView alloc] initWithFrame:CGRectMake(20, 390, 340, 64)];
    childVCView.probeTag = @"childVCView";
    childVCView.backgroundColor = UIColor.tertiarySystemBackgroundColor;
    self.childVC.view = childVCView;
    [self addChildViewController:self.childVC];
    [self.view addSubview:childVCView];
    [self.childVC didMoveToParentViewController:self];

    self.unloadedVC = [[TCBChildViewController alloc] init];
    self.unloadedVC.probeTag = @"unloadedVC";
    [self addChildViewController:self.unloadedVC];
    [self.unloadedVC didMoveToParentViewController:self];

    gTintProviderCalls = 0;
    gPlainTintCalls = 0;
    UIColor *dynamicTint = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        gTintProviderCalls += 1;
        if (traits.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return [UIColor colorWithRed:0.0 green:0.0 blue:1.0 alpha:1.0];
        }
        return [UIColor colorWithRed:1.0 green:0.0 blue:0.0 alpha:1.0];
    }];

    self.symbolTintView = [[UIImageView alloc] initWithFrame:CGRectMake(20, 470, 24, 24)];
    self.symbolTintView.backgroundColor = UIColor.clearColor;
    self.symbolTintView.opaque = NO;
    self.symbolTintView.image = [UIImage systemImageNamed:@"star.fill"];
    self.symbolTintView.tintColor = dynamicTint;
    [self.view addSubview:self.symbolTintView];

    self.templateTintView = [[UIImageView alloc] initWithFrame:CGRectMake(56, 470, 24, 24)];
    self.templateTintView.backgroundColor = UIColor.clearColor;
    self.templateTintView.opaque = NO;
    self.templateTintView.image = makeTemplateAlphaImage();
    self.templateTintView.tintColor = dynamicTint;
    [self.view addSubview:self.templateTintView];

    UIColor *plainTint = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        (void)traits;
        gPlainTintCalls += 1;
        return UIColor.systemGreenColor;
    }];
    self.plainTintView = [[UIView alloc] initWithFrame:CGRectMake(92, 470, 24, 24)];
    self.plainTintView.tintColor = plainTint;
    [self.view addSubview:self.plainTintView];
    printf("TCB_PLAIN_TINT phase=after_set calls=%ld\n", (long)gPlainTintCalls);

    UIButton *chain9Button = [UIButton buttonWithType:UIButtonTypeSystem];
    chain9Button.frame = CGRectMake(20, 514, 260, 44);
    chain9Button.accessibilityIdentifier = @"tcb.chain9";
    [chain9Button setTitle:@"Kette 9" forState:UIControlStateNormal];
    [chain9Button addTarget:self action:@selector(probeChainNine) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:chain9Button];

    self.chain9Label = [[UILabel alloc] initWithFrame:CGRectMake(20, 568, 340, 32)];
    self.chain9Label.accessibilityIdentifier = @"tcb.chain9_status";
    self.chain9Label.text = @"Chain9: idle";
    self.chain9Label.textColor = UIColor.secondaryLabelColor;
    [self.view addSubview:self.chain9Label];

    [self logProviderAndTraitProfiles];
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    logTraitCallback("rootVC", self.traitCollection, previousTraitCollection);
}
#pragma clang diagnostic pop

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.didRunStartupPhases) {
        return;
    }
    self.didRunStartupPhases = YES;
    UIWindow *window = self.view.window;
    gLoggingEnabled = YES;

    logTintedViewPixels("symbol", "initial_light", self.symbolTintView);
    logTintedViewPixels("template", "initial_light", self.templateTintView);

    printf("TCB_PHASE coalesced_noop\n");
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    [window updateTraitsIfNeeded];
    printf("TCB_MARK after_coalesced_noop cb=%ld\n", (long)gCallbackCount);

    printf("TCB_PHASE sync_dark\n");
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [window updateTraitsIfNeeded];
    printf("TCB_MARK after_sync_dark cb=%ld\n", (long)gCallbackCount);
    logTintedViewPixels("symbol", "sync_dark", self.symbolTintView);
    logTintedViewPixels("template", "sync_dark", self.templateTintView);
    printf("TCB_PLAIN_TINT phase=after_sync_dark calls=%ld\n", (long)gPlainTintCalls);

    printf("TCB_PHASE sync_light\n");
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    [window updateTraitsIfNeeded];
    printf("TCB_MARK after_sync_light cb=%ld\n", (long)gCallbackCount);
    logTintedViewPixels("symbol", "sync_light", self.symbolTintView);
    logTintedViewPixels("template", "sync_light", self.templateTintView);
    printf("TCB_PLAIN_TINT phase=after_sync_light calls=%ld\n", (long)gPlainTintCalls);

    [self runLoadedUnattachedAndDetachProbes];

    gLoggingEnabled = NO;
    [self performSelector:@selector(markStartupReady) withObject:nil afterDelay:0];
}

- (void)markStartupReady {
    self.statusLabel.text = [NSString stringWithFormat:@"Style: Light (cb=%ld)", (long)gCallbackCount];
}

- (void)runLoadedUnattachedAndDetachProbes {
    UIWindow *window = self.view.window;
    TCBChildViewController *lc = [[TCBChildViewController alloc] init];
    lc.probeTag = @"loadedChildVC";
    TCBProbeView *lcView = [[TCBProbeView alloc] initWithFrame:CGRectMake(20, 616, 160, 40)];
    lcView.probeTag = @"loadedChildView";
    lc.view = lcView;
    [self addChildViewController:lc];
    [lc didMoveToParentViewController:self];

    UITraitCollection *childOverride = [UITraitCollection traitCollectionWithTraitsFromCollections:@[
        [UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassRegular],
        [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryExtraExtraLarge]
    ]];
    [self setOverrideTraitCollection:childOverride forChildViewController:lc];

    printf("TCB_PHASE loaded_unattached_dark\n");
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [window updateTraitsIfNeeded];
    logLoadedChildState("unattached_dark", self, lc, lcView, childOverride);

    printf("TCB_PHASE loaded_attach_dark\n");
    [self.view addSubview:lcView];
    [window updateTraitsIfNeeded];
    logLoadedChildState("attached_dark", self, lc, lcView, childOverride);

    printf("TCB_PHASE loaded_detach_to_light\n");
    [lcView removeFromSuperview];
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    [window updateTraitsIfNeeded];
    logLoadedChildState("detached_light", self, lc, lcView, childOverride);

    printf("TCB_PHASE loaded_reattach_light\n");
    [self.view addSubview:lcView];
    [window updateTraitsIfNeeded];
    logLoadedChildState("reattached_light", self, lc, lcView, childOverride);

    [lc willMoveToParentViewController:nil];
    [lcView removeFromSuperview];
    [lc removeFromParentViewController];
    [window updateTraitsIfNeeded];
}

- (void)probeChainNine {
    printf("TCB_PHASE chain_9\n");
    fflush(stdout);
    UITraitCollection *dark = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
    UIColor *chain9 = makeProviderChain(9);
    CGFloat r9 = 0, g9 = 0, b9 = 0, a9 = 0;
    gChainProviderCalls = 0;
    [[chain9 resolvedColorWithTraitCollection:dark] getRed:&r9 green:&g9 blue:&b9 alpha:&a9];
    NSInteger calls9 = gChainProviderCalls;
    printf("TCB_CHAIN len=9 rgba=%.3f,%.3f,%.3f,%.3f calls=%ld\n", r9, g9, b9, a9, (long)calls9);
    fflush(stdout);
    self.chain9Label.text = [NSString stringWithFormat:@"Chain9: calls=%ld", (long)calls9];
}

- (void)toggleAppearance {
    self.toggleStep += 1;
    gLoggingEnabled = YES;
    UIWindow *window = self.view.window;
    UIUserInterfaceStyle next = (window.overrideUserInterfaceStyle == UIUserInterfaceStyleDark)
        ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark;
    printf("TCB_PHASE toggle_%ld_to_%s\n",
           (long)self.toggleStep, next == UIUserInterfaceStyleDark ? "dark" : "light");
    window.overrideUserInterfaceStyle = next;
    printf("TCB_MARK after_set_toggle_%ld cb=%ld\n", (long)self.toggleStep, (long)gCallbackCount);
    [self performSelector:@selector(finishToggle) withObject:nil afterDelay:0];
}

- (void)finishToggle {
    NSString *name = (self.view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) ? @"Dark" : @"Light";
    self.statusLabel.text = [NSString stringWithFormat:@"Style: %@ (cb=%ld)", name, (long)gCallbackCount];
    printf("TCB_MARK after_delay_%ld style=%ld cb=%ld\n",
           (long)self.toggleStep, (long)self.view.traitCollection.userInterfaceStyle, (long)gCallbackCount);
    gLoggingEnabled = NO;
}

- (void)logProviderAndTraitProfiles {
    UITraitCollection *light = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight];
    UITraitCollection *dark = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];

    __block NSInteger providerCalls = 0;
    UIColor *provider = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        providerCalls += 1;
        if (traits.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return [UIColor colorWithRed:0.80 green:0.10 blue:0.20 alpha:1.0];
        }
        return [UIColor colorWithRed:0.10 green:0.60 blue:0.80 alpha:1.0];
    }];
    printf("TCB_PROVIDER create calls=%ld\n", (long)providerCalls);

    CGFloat lr = 0, lg = 0, lb = 0, la = 0;
    CGFloat dr = 0, dg = 0, db = 0, da = 0;
    [[provider resolvedColorWithTraitCollection:light] getRed:&lr green:&lg blue:&lb alpha:&la];
    [[provider resolvedColorWithTraitCollection:dark] getRed:&dr green:&dg blue:&db alpha:&da];
    printf("TCB_PROVIDER resolved light=%.3f,%.3f,%.3f,%.3f dark=%.3f,%.3f,%.3f,%.3f calls=%ld\n",
           lr, lg, lb, la, dr, dg, db, da, (long)providerCalls);

    NSInteger callsBeforeAlpha = providerCalls;
    UIColor *translucent = [provider colorWithAlphaComponent:0.5];
    printf("TCB_PROVIDER alpha_create deltaCalls=%ld\n", (long)(providerCalls - callsBeforeAlpha));
    [[translucent resolvedColorWithTraitCollection:light] getRed:&lr green:&lg blue:&lb alpha:&la];
    [[translucent resolvedColorWithTraitCollection:dark] getRed:&dr green:&dg blue:&db alpha:&da];
    printf("TCB_PROVIDER alpha_resolved light=%.3f,%.3f,%.3f,%.3f dark=%.3f,%.3f,%.3f,%.3f\n",
           lr, lg, lb, la, dr, dg, db, da);

    UIColor *nested = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        return UIColor.systemBackgroundColor;
    }];
    [[nested resolvedColorWithTraitCollection:light] getRed:&lr green:&lg blue:&lb alpha:&la];
    [[nested resolvedColorWithTraitCollection:dark] getRed:&dr green:&dg blue:&db alpha:&da];
    printf("TCB_PROVIDER nested light=%.3f,%.3f,%.3f,%.3f dark=%.3f,%.3f,%.3f,%.3f\n",
           lr, lg, lb, la, dr, dg, db, da);

    NSInteger styleBeforePerform = UITraitCollection.currentTraitCollection.userInterfaceStyle;
    [light performAsCurrentTraitCollection:^{
        CGFloat or_ = 0, og = 0, ob = 0, oa = 0;
        [provider getRed:&or_ green:&og blue:&ob alpha:&oa];
        printf("TCB_CURRENT outer style=%ld rgba=%.3f,%.3f,%.3f,%.3f\n",
               (long)UITraitCollection.currentTraitCollection.userInterfaceStyle, or_, og, ob, oa);
        [dark performAsCurrentTraitCollection:^{
            CGFloat ir = 0, ig = 0, ib = 0, ia = 0;
            [provider getRed:&ir green:&ig blue:&ib alpha:&ia];
            CGColorRef cg = provider.CGColor;
            const CGFloat *c = cg ? CGColorGetComponents(cg) : NULL;
            size_t n = cg ? CGColorGetNumberOfComponents(cg) : 0;
            printf("TCB_CURRENT inner style=%ld rgba=%.3f,%.3f,%.3f,%.3f cg=%.3f,%.3f,%.3f,%.3f\n",
                   (long)UITraitCollection.currentTraitCollection.userInterfaceStyle,
                   ir, ig, ib, ia,
                   (c && n >= 4) ? c[0] : -1.0, (c && n >= 4) ? c[1] : -1.0,
                   (c && n >= 4) ? c[2] : -1.0, (c && n >= 4) ? c[3] : -1.0);
        }];
        printf("TCB_CURRENT restored_outer style=%ld\n",
               (long)UITraitCollection.currentTraitCollection.userInterfaceStyle);
    }];
    printf("TCB_CURRENT restored_root same=%d\n",
           UITraitCollection.currentTraitCollection.userInterfaceStyle == styleBeforePerform ? 1 : 0);

    UITraitCollection *regularW = [UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassRegular];
    UITraitCollection *unspecStyle = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleUnspecified];
    UITraitCollection *unspecW = [UITraitCollection traitCollectionWithHorizontalSizeClass:UIUserInterfaceSizeClassUnspecified];
    UITraitCollection *empty = [[UITraitCollection alloc] init];
    UITraitCollection *merged = [UITraitCollection traitCollectionWithTraitsFromCollections:@[
        dark, regularW, unspecStyle, unspecW, empty
    ]];
    UITraitCollection *lightRegular = [UITraitCollection traitCollectionWithTraitsFromCollections:@[light, regularW]];
    printf("TCB_TRAIT merge style=%ld h=%ld emptyEqUnspec=%d diffLD=%d diffLLR=%d diffNil=%d\n",
           (long)merged.userInterfaceStyle, (long)merged.horizontalSizeClass,
           [empty isEqual:unspecStyle] ? 1 : 0,
           [light hasDifferentColorAppearanceComparedToTraitCollection:dark] ? 1 : 0,
           [light hasDifferentColorAppearanceComparedToTraitCollection:lightRegular] ? 1 : 0,
           [light hasDifferentColorAppearanceComparedToTraitCollection:nil] ? 1 : 0);

    UIViewController *p = [[UIViewController alloc] init];
    UIViewController *c = [[UIViewController alloc] init];
    UIViewController *g = [[UIViewController alloc] init];
    [p addChildViewController:c];
    [c addChildViewController:g];
    p.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UITraitCollection *xxl = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:
        UIContentSizeCategoryExtraExtraLarge];
    [p setOverrideTraitCollection:xxl forChildViewController:c];
    UITraitCollection *stored = [p overrideTraitCollectionForChildViewController:c];
    printf("TCB_TRAIT unloaded loaded=%d,%d,%d styles=%ld,%ld,%ld gcCat=%s storedEq=%d\n",
           p.isViewLoaded ? 1 : 0, c.isViewLoaded ? 1 : 0, g.isViewLoaded ? 1 : 0,
           (long)p.traitCollection.userInterfaceStyle,
           (long)c.traitCollection.userInterfaceStyle,
           (long)g.traitCollection.userInterfaceStyle,
           g.traitCollection.preferredContentSizeCategory.UTF8String ?: "",
           [stored isEqual:xxl] ? 1 : 0);

    UIColor *chain8 = makeProviderChain(8);
    CGFloat r8 = 0, g8 = 0, b8 = 0, a8 = 0;
    gChainProviderCalls = 0;
    [[chain8 resolvedColorWithTraitCollection:dark] getRed:&r8 green:&g8 blue:&b8 alpha:&a8];
    NSInteger calls8 = gChainProviderCalls;
    printf("TCB_CHAIN len=8 rgba=%.3f,%.3f,%.3f,%.3f calls=%ld\n", r8, g8, b8, a8, (long)calls8);
}

@end
