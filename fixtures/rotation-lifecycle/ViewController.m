#import "ViewController.h"
#include <math.h>
#include <stdio.h>

static NSUInteger gGlobalSeq = 0;
static NSMutableDictionary<NSString *, NSNumber *> *gPhaseSeqs = nil;
static NSString *gPhase = @"startup";
static BOOL gDidInitialAppear = NO;
static BOOL gInTransition = NO;
static NSInteger gRotationGeneration = 0;

static double cleanZero(double v) {
    return fabs(v) < 1e-6 ? 0.0 : v;
}

static const char *cstr(NSString *s) {
    return s ? s.UTF8String : "nil";
}

static NSString *sizeStr(CGSize s) {
    return [NSString stringWithFormat:@"%.1f,%.1f", cleanZero(s.width), cleanZero(s.height)];
}

static NSString *rectStr(CGRect r) {
    return [NSString stringWithFormat:@"%.1f,%.1f,%.1f,%.1f",
            cleanZero(r.origin.x), cleanZero(r.origin.y),
            cleanZero(r.size.width), cleanZero(r.size.height)];
}

static NSString *insetsStr(UIEdgeInsets i) {
    return [NSString stringWithFormat:@"%.1f,%.1f,%.1f,%.1f",
            cleanZero(i.top), cleanZero(i.left),
            cleanZero(i.bottom), cleanZero(i.right)];
}

static NSString *tfStr(CGAffineTransform t) {
    return [NSString stringWithFormat:@"%.3f,%.3f,%.3f,%.3f",
            cleanZero(t.a), cleanZero(t.b), cleanZero(t.c), cleanZero(t.d)];
}

static UIInterfaceOrientation currentInterfaceOrientation(UIWindow *window) {
    UIWindowScene *scene = window.windowScene;
    return scene ? scene.interfaceOrientation : UIInterfaceOrientationUnknown;
}

static void beginRotationPhaseIfNeeded(const char *trigger) {
    if (!gDidInitialAppear || gInTransition) {
        return;
    }
    gInTransition = YES;
    gRotationGeneration += 1;
    gPhase = [NSString stringWithFormat:@"rot%ld", (long)gRotationGeneration];
    printf("ROT_PHASE name=%s trigger=%s\n", cstr(gPhase), trigger);
    fflush(stdout);
}

static void logCB(const char *owner, const char *event, NSString *detail) {
    if (!gPhaseSeqs) {
        gPhaseSeqs = [NSMutableDictionary dictionary];
    }
    NSUInteger seq = gPhaseSeqs[gPhase].unsignedIntegerValue + 1;
    gPhaseSeqs[gPhase] = @(seq);
    gGlobalSeq += 1;
    printf("ROT_CB phase=%s seq=%lu global=%lu owner=%s event=%s%s%s\n",
           cstr(gPhase), (unsigned long)seq, (unsigned long)gGlobalSeq,
           owner, event,
           detail.length ? " " : "", detail.length ? detail.UTF8String : "");
    fflush(stdout);
}

@interface RLProbeView : UIView
@property (nonatomic, copy) NSString *probeTag;
@end

@implementation RLProbeView

- (void)layoutSubviews {
    [super layoutSubviews];
    logCB(self.probeTag.UTF8String ?: "view", "layoutSubviews",
          [NSString stringWithFormat:@"frame=%@ bounds=%@",
           rectStr(self.frame), sizeStr(self.bounds.size)]);
}

- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
    logCB(self.probeTag.UTF8String ?: "view", "safeAreaInsetsDidChange",
          [NSString stringWithFormat:@"insets=%@", insetsStr(self.safeAreaInsets)]);
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    NSInteger prevH = previousTraitCollection ? previousTraitCollection.horizontalSizeClass : -1;
    NSInteger prevV = previousTraitCollection ? previousTraitCollection.verticalSizeClass : -1;
    logCB(self.probeTag.UTF8String ?: "view", "traitCollectionDidChange",
          [NSString stringWithFormat:@"prevH=%ld prevV=%ld curH=%ld curV=%ld",
           (long)prevH, (long)prevV,
           (long)self.traitCollection.horizontalSizeClass,
           (long)self.traitCollection.verticalSizeClass]);
}
#pragma clang diagnostic pop

@end

@interface RLChildViewController : UIViewController
@property (nonatomic, copy) NSString *probeTag;
@property (nonatomic, assign) BOOL keepUnloaded;
@end

@implementation RLChildViewController

- (void)loadView {
    RLProbeView *v = [[RLProbeView alloc] initWithFrame:CGRectMake(0, 0, 100, 64)];
    v.probeTag = [NSString stringWithFormat:@"%@View", self.probeTag ?: @"child"];
    v.backgroundColor = [UIColor colorWithRed:0.15 green:0.55 blue:0.45 alpha:1.0];
    self.view = v;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    logCB(self.probeTag.UTF8String ?: "childVC", "viewDidLoad",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    logCB(self.probeTag.UTF8String ?: "childVC", "viewWillAppear", nil);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    logCB(self.probeTag.UTF8String ?: "childVC", "viewDidAppear", nil);
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    logCB(self.probeTag.UTF8String ?: "childVC", "viewWillLayoutSubviews",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    logCB(self.probeTag.UTF8String ?: "childVC", "viewDidLayoutSubviews",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);
}

- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    if (self.keepUnloaded || !self.isViewLoaded) {
        logCB(self.probeTag.UTF8String ?: "childVC", "viewSafeAreaInsetsDidChange", @"loaded=0");
        return;
    }
    logCB(self.probeTag.UTF8String ?: "childVC", "viewSafeAreaInsetsDidChange",
          [NSString stringWithFormat:@"insets=%@", insetsStr(self.view.safeAreaInsets)]);
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    NSInteger prevH = previousTraitCollection ? previousTraitCollection.horizontalSizeClass : -1;
    NSInteger prevV = previousTraitCollection ? previousTraitCollection.verticalSizeClass : -1;
    logCB(self.probeTag.UTF8String ?: "childVC", "traitCollectionDidChange",
          [NSString stringWithFormat:@"loaded=%d prevH=%ld prevV=%ld curH=%ld curV=%ld",
           self.isViewLoaded ? 1 : 0, (long)prevH, (long)prevV,
           (long)self.traitCollection.horizontalSizeClass,
           (long)self.traitCollection.verticalSizeClass]);
}
#pragma clang diagnostic pop

- (void)willTransitionToTraitCollection:(UITraitCollection *)newCollection
              withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    logCB(self.probeTag.UTF8String ?: "childVC", "willTransitionToTraitCollection",
          [NSString stringWithFormat:@"loaded=%d newH=%ld newV=%ld curH=%ld curV=%ld",
           self.isViewLoaded ? 1 : 0,
           (long)newCollection.horizontalSizeClass, (long)newCollection.verticalSizeClass,
           (long)self.traitCollection.horizontalSizeClass, (long)self.traitCollection.verticalSizeClass]);
    [super willTransitionToTraitCollection:newCollection withTransitionCoordinator:coordinator];
}

- (void)viewWillTransitionToSize:(CGSize)size
       withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    const char *owner = self.probeTag.UTF8String ?: "childVC";
    if (self.keepUnloaded || !self.isViewLoaded) {
        logCB(owner, "viewWillTransitionToSize",
              [NSString stringWithFormat:@"loaded=%d target=%@ animated=%d tf=%@",
               self.isViewLoaded ? 1 : 0, sizeStr(size),
               [coordinator isAnimated] ? 1 : 0, tfStr(coordinator.targetTransform)]);
    } else {
        logCB(owner, "viewWillTransitionToSize",
              [NSString stringWithFormat:@"loaded=1 target=%@ curBounds=%@ animated=%d tf=%@",
               sizeStr(size), sizeStr(self.view.bounds.size),
               [coordinator isAnimated] ? 1 : 0, tfStr(coordinator.targetTransform)]);
    }
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];

    __weak RLChildViewController *weakSelf = self;
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        RLChildViewController *strongSelf = weakSelf;
        if (!strongSelf) { return; }
        const char *tag = strongSelf.probeTag.UTF8String ?: "childVC";
        if (strongSelf.keepUnloaded || !strongSelf.isViewLoaded) {
            logCB(tag, "transitionAlongside",
                  [NSString stringWithFormat:@"loaded=%d h=%ld v=%ld",
                   strongSelf.isViewLoaded ? 1 : 0,
                   (long)strongSelf.traitCollection.horizontalSizeClass,
                   (long)strongSelf.traitCollection.verticalSizeClass]);
        } else {
            logCB(tag, "transitionAlongside",
                  [NSString stringWithFormat:@"loaded=1 curBounds=%@ h=%ld v=%ld",
                   sizeStr(strongSelf.view.bounds.size),
                   (long)strongSelf.traitCollection.horizontalSizeClass,
                   (long)strongSelf.traitCollection.verticalSizeClass]);
        }
    } completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        RLChildViewController *strongSelf = weakSelf;
        if (!strongSelf) { return; }
        const char *tag = strongSelf.probeTag.UTF8String ?: "childVC";
        if (strongSelf.keepUnloaded || !strongSelf.isViewLoaded) {
            logCB(tag, "transitionCompletion",
                  [NSString stringWithFormat:@"loaded=%d cancelled=%d h=%ld v=%ld",
                   strongSelf.isViewLoaded ? 1 : 0, context.isCancelled ? 1 : 0,
                   (long)strongSelf.traitCollection.horizontalSizeClass,
                   (long)strongSelf.traitCollection.verticalSizeClass]);
        } else {
            logCB(tag, "transitionCompletion",
                  [NSString stringWithFormat:@"loaded=1 cancelled=%d curBounds=%@ h=%ld v=%ld",
                   context.isCancelled ? 1 : 0, sizeStr(strongSelf.view.bounds.size),
                   (long)strongSelf.traitCollection.horizontalSizeClass,
                   (long)strongSelf.traitCollection.verticalSizeClass]);
        }
    }];
}

@end

@interface ViewController ()
@property (nonatomic, strong) RLProbeView *alBox;
@property (nonatomic, strong) RLProbeView *arBox;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) RLChildViewController *childVC;
@property (nonatomic, strong) RLChildViewController *unloadedVC;
- (void)logStateAndGeometryForPhase:(NSString *)phase;
@end

@implementation ViewController

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAllButUpsideDown;
}

- (void)loadView {
    RLProbeView *root = [[RLProbeView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    root.probeTag = @"rootView";
    root.backgroundColor = [UIColor colorWithRed:0.95 green:0.96 blue:0.98 alpha:1.0];
    self.view = root;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    logCB("rootVC", "viewDidLoad",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);

    // 1. Auto Layout box pinned to safeAreaLayoutGuide (leading/trailing +16, top +12, h=56).
    self.alBox = [[RLProbeView alloc] initWithFrame:CGRectZero];
    self.alBox.probeTag = @"alBox";
    self.alBox.translatesAutoresizingMaskIntoConstraints = NO;
    self.alBox.backgroundColor = [UIColor colorWithRed:0.12 green:0.35 blue:0.78 alpha:1.0];
    [self.view addSubview:self.alBox];
    [NSLayoutConstraint activateConstraints:@[
        [self.alBox.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:16.0],
        [self.alBox.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-16.0],
        [self.alBox.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12.0],
        [self.alBox.heightAnchor constraintEqualToConstant:56.0],
    ]];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 6.0, 300.0, 22.0)];
    self.titleLabel.accessibilityIdentifier = @"rot.title";
    self.titleLabel.text = @"Rotation Lifecycle Fixture";
    self.titleLabel.textColor = [UIColor whiteColor];
    self.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    [self.alBox addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 30.0, 300.0, 20.0)];
    self.statusLabel.accessibilityIdentifier = @"rot.status";
    self.statusLabel.text = @"INIT";
    self.statusLabel.textColor = [UIColor whiteColor];
    self.statusLabel.font = [UIFont systemFontOfSize:14.0];
    [self.alBox addSubview:self.statusLabel];

    // 2. Autoresizing box (FlexibleWidth | FlexibleHeight) that stays non-overlapping in both orientations.
    CGSize rootSize = self.view.bounds.size;
    self.arBox = [[RLProbeView alloc] initWithFrame:CGRectMake(20.0, 148.0, rootSize.width - 40.0, rootSize.height - 260.0)];
    self.arBox.probeTag = @"arBox";
    self.arBox.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.arBox.backgroundColor = [UIColor colorWithRed:0.85 green:0.52 blue:0.14 alpha:1.0];
    [self.view addSubview:self.arBox];

    // 3. Loaded and attached child VC with autoresizing (FlexibleWidth | FlexibleTopMargin).
    self.childVC = [[RLChildViewController alloc] init];
    self.childVC.probeTag = @"childVC";
    [self addChildViewController:self.childVC];
    self.childVC.view.frame = CGRectMake(20.0, rootSize.height - 96.0, rootSize.width - 40.0, 64.0);
    self.childVC.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    [self.view addSubview:self.childVC.view];
    [self.childVC didMoveToParentViewController:self];

    // 4. Unloaded child VC (must stay isViewLoaded == NO across rotations).
    self.unloadedVC = [[RLChildViewController alloc] init];
    self.unloadedVC.probeTag = @"unloadedVC";
    self.unloadedVC.keepUnloaded = YES;
    [self addChildViewController:self.unloadedVC];
    [self.unloadedVC didMoveToParentViewController:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    logCB("rootVC", "viewWillAppear", nil);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    logCB("rootVC", "viewDidAppear", nil);
    if (!gDidInitialAppear) {
        gDidInitialAppear = YES;
        [self logStateAndGeometryForPhase:@"portrait_ready"];
        self.statusLabel.text = @"PORTRAIT_READY";
    }
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    logCB("rootVC", "viewWillLayoutSubviews",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    logCB("rootVC", "viewDidLayoutSubviews",
          [NSString stringWithFormat:@"bounds=%@", sizeStr(self.view.bounds.size)]);
}

- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    logCB("rootVC", "viewSafeAreaInsetsDidChange",
          [NSString stringWithFormat:@"insets=%@", insetsStr(self.view.safeAreaInsets)]);
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    NSInteger prevH = previousTraitCollection ? previousTraitCollection.horizontalSizeClass : -1;
    NSInteger prevV = previousTraitCollection ? previousTraitCollection.verticalSizeClass : -1;
    logCB("rootVC", "traitCollectionDidChange",
          [NSString stringWithFormat:@"prevH=%ld prevV=%ld curH=%ld curV=%ld",
           (long)prevH, (long)prevV,
           (long)self.traitCollection.horizontalSizeClass,
           (long)self.traitCollection.verticalSizeClass]);
}
#pragma clang diagnostic pop

- (void)willTransitionToTraitCollection:(UITraitCollection *)newCollection
              withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    beginRotationPhaseIfNeeded("willTransitionToTraitCollection");
    logCB("rootVC", "willTransitionToTraitCollection",
          [NSString stringWithFormat:@"newH=%ld newV=%ld curH=%ld curV=%ld",
           (long)newCollection.horizontalSizeClass, (long)newCollection.verticalSizeClass,
           (long)self.traitCollection.horizontalSizeClass, (long)self.traitCollection.verticalSizeClass]);
    [super willTransitionToTraitCollection:newCollection withTransitionCoordinator:coordinator];
}

- (void)viewWillTransitionToSize:(CGSize)size
       withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    beginRotationPhaseIfNeeded("viewWillTransitionToSize");
    NSInteger myGen = gRotationGeneration;
    BOOL toLandscape = size.width > size.height;
    logCB("rootVC", "viewWillTransitionToSize",
          [NSString stringWithFormat:@"target=%@ curBounds=%@ winBounds=%@ animated=%d dur=%.3f tf=%@ io=%ld",
           sizeStr(size), sizeStr(self.view.bounds.size), sizeStr(self.view.window.bounds.size),
           [coordinator isAnimated] ? 1 : 0, cleanZero(coordinator.transitionDuration),
           tfStr(coordinator.targetTransform), (long)currentInterfaceOrientation(self.view.window)]);
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];

    __weak ViewController *weakSelf = self;
    void (^finishBlock)(BOOL) = ^(BOOL cancelled) {
        ViewController *strongSelf = weakSelf;
        if (!strongSelf) { return; }
        logCB("rootVC", "transitionCompletion",
              [NSString stringWithFormat:@"cancelled=%d curBounds=%@ winBounds=%@ h=%ld v=%ld io=%ld",
               cancelled ? 1 : 0, sizeStr(strongSelf.view.bounds.size),
               sizeStr(strongSelf.view.window.bounds.size),
               (long)strongSelf.traitCollection.horizontalSizeClass,
               (long)strongSelf.traitCollection.verticalSizeClass,
               (long)currentInterfaceOrientation(strongSelf.view.window)]);
        if (!gDidInitialAppear || myGen <= 0) {
            return;
        }
        NSString *donePhase = [NSString stringWithFormat:@"rot%ld_done", (long)myGen];
        [strongSelf logStateAndGeometryForPhase:donePhase];
        gInTransition = NO;
        gPhase = [NSString stringWithFormat:@"rot%ld_post", (long)myGen];
        strongSelf.statusLabel.text = [NSString stringWithFormat:@"%s_%ld",
                                       toLandscape ? "LANDSCAPE" : "PORTRAIT", (long)myGen];
        if (myGen == 4) {
            printf("ROT_DONE transitions=4\n");
            fflush(stdout);
        }
    };

    if (!coordinator) {
        finishBlock(NO);
        return;
    }

    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        ViewController *strongSelf = weakSelf;
        if (!strongSelf) { return; }
        logCB("rootVC", "transitionAlongside",
              [NSString stringWithFormat:@"curBounds=%@ winBounds=%@ safe=%@ h=%ld v=%ld io=%ld",
               sizeStr(strongSelf.view.bounds.size), sizeStr(strongSelf.view.window.bounds.size),
               insetsStr(strongSelf.view.safeAreaInsets),
               (long)strongSelf.traitCollection.horizontalSizeClass,
               (long)strongSelf.traitCollection.verticalSizeClass,
               (long)currentInterfaceOrientation(strongSelf.view.window)]);
    } completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        finishBlock(context.isCancelled);
    }];
}

- (void)logStateAndGeometryForPhase:(NSString *)phase {
    UIWindow *win = self.view.window;
    UIScreen *screen = UIScreen.mainScreen;
    printf("ROT_STATE phase=%s screen=%s fixed=%s window=%s rootBounds=%s io=%ld h=%ld v=%ld safe=%s unloadedLoaded=%d unloadedH=%ld unloadedV=%ld\n",
           cstr(phase),
           sizeStr(screen.bounds.size).UTF8String,
           sizeStr(screen.fixedCoordinateSpace.bounds.size).UTF8String,
           sizeStr(win.bounds.size).UTF8String,
           sizeStr(self.view.bounds.size).UTF8String,
           (long)currentInterfaceOrientation(win),
           (long)self.traitCollection.horizontalSizeClass,
           (long)self.traitCollection.verticalSizeClass,
           insetsStr(self.view.safeAreaInsets).UTF8String,
           self.unloadedVC.isViewLoaded ? 1 : 0,
           (long)self.unloadedVC.traitCollection.horizontalSizeClass,
           (long)self.unloadedVC.traitCollection.verticalSizeClass);
    printf("ROT_GEO phase=%s alBox=%s arBox=%s childVCView=%s\n",
           cstr(phase),
           rectStr(self.alBox.frame).UTF8String,
           rectStr(self.arBox.frame).UTF8String,
           rectStr(self.childVC.view.frame).UTF8String);
    fflush(stdout);
}

@end
