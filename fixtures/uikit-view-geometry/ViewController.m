#import "ViewController.h"

#import <math.h>
#import <unistd.h>

static void F2Write(NSString *line) {
    NSData *data = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    if (data.length) {
        (void)write(STDOUT_FILENO, data.bytes, data.length);
    }
}

static NSMutableArray<NSString *> *F2Order;
static NSUInteger F2Checks;
static NSUInteger F2Failures;

static NSString *F2Rect(CGRect rect) {
    return [NSString stringWithFormat:@"%.3f,%.3f,%.3f,%.3f",
            rect.origin.x, rect.origin.y, rect.size.width, rect.size.height];
}

static NSString *F2Point(CGPoint point) {
    return [NSString stringWithFormat:@"%.3f,%.3f", point.x, point.y];
}

static NSString *F2Transform(CGAffineTransform transform) {
    return [NSString stringWithFormat:@"%.4f,%.4f,%.4f,%.4f,%.4f,%.4f",
            transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty];
}

static BOOL F2Near(double left, double right) {
    return fabs(left - right) <= 0.01;
}

static void F2Check(NSString *name, BOOL ok, NSString *detail) {
    F2Checks += 1;
    if (!ok) F2Failures += 1;
    F2Write([NSString stringWithFormat:@"F2_CHECK name=%@ ok=%d%@", name, ok ? 1 : 0,
             detail.length ? [@" detail=" stringByAppendingString:detail] : @""]);
}

static void F2Mark(NSString *step) {
    if (F2Order != nil) {
        [F2Order addObject:step];
    }
    F2Write([NSString stringWithFormat:@"F2_STEP=%@", step]);
}

static NSUInteger F2IndexOf(NSString *step) {
    return [F2Order indexOfObject:step];
}

/* A plain UIView: its userInteractionEnabled stays YES, unlike a UILabel. */
@interface F2ProbeView : UIView
@property (nonatomic, copy) NSString *probeName;
@end

@implementation F2ProbeView

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.probeName.length) {
        F2Write([NSString stringWithFormat:@"F2_LAYOUT name=%@ bounds=%@ center=%@",
                 self.probeName, F2Rect(self.bounds), F2Point(self.center)]);
        F2Mark([@"layout:" stringByAppendingString:self.probeName]);
    }
}

@end

@interface ViewController ()
@property (nonatomic, strong) F2ProbeView *canvas;
@property (nonatomic, strong) F2ProbeView *outer;
@property (nonatomic, strong) F2ProbeView *middle;
@property (nonatomic, strong) F2ProbeView *leaf;
@property (nonatomic, strong) F2ProbeView *hiddenLeaf;
@property (nonatomic, strong) F2ProbeView *sibling;
@property (nonatomic, strong) F2ProbeView *unclipped;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *orderLabel;
@property (nonatomic) BOOL didRun;
@end

@implementation ViewController

- (F2ProbeView *)probeNamed:(NSString *)name
                        tag:(NSInteger)tag
                      frame:(CGRect)frame
                  superview:(UIView *)superview {
    F2ProbeView *probe = [[F2ProbeView alloc] initWithFrame:frame];
    probe.probeName = name;
    probe.tag = tag;
    probe.accessibilityIdentifier = [NSString stringWithFormat:@"f2.%@", name];
    [superview addSubview:probe];
    return probe;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    F2Order = [NSMutableArray array];
    F2Mark(@"viewDidLoad");

    self.view.backgroundColor = [UIColor whiteColor];

    self.canvas = [self probeNamed:@"canvas" tag:1
                             frame:CGRectMake(20.0, 60.0, 340.0, 600.0)
                         superview:self.view];
    self.canvas.clipsToBounds = YES;
    self.canvas.backgroundColor = [UIColor lightGrayColor];

    self.outer = [self probeNamed:@"outer" tag:2
                            frame:CGRectMake(20.0, 20.0, 300.0, 300.0)
                        superview:self.canvas];
    self.outer.transform = CGAffineTransformMakeRotation(15.0 * M_PI / 180.0);
    self.outer.alpha = 0.8;
    self.outer.clipsToBounds = YES;
    self.outer.backgroundColor = [UIColor yellowColor];

    self.middle = [self probeNamed:@"middle" tag:3
                             frame:CGRectMake(30.0, 30.0, 200.0, 200.0)
                         superview:self.outer];
    self.middle.transform = CGAffineTransformScale(
        CGAffineTransformMakeRotation(-20.0 * M_PI / 180.0), 0.75, 0.75);
    self.middle.alpha = 0.6;
    self.middle.backgroundColor = [UIColor greenColor];

    self.leaf = [self probeNamed:@"leaf" tag:4
                           frame:CGRectMake(20.0, 30.0, 120.0, 60.0)
                       superview:self.middle];
    self.leaf.transform = CGAffineTransformMakeScale(1.25, 1.25);
    self.leaf.alpha = 0.5;
    self.leaf.backgroundColor = [UIColor redColor];

    self.hiddenLeaf = [self probeNamed:@"hiddenLeaf" tag:5
                                 frame:CGRectMake(20.0, 140.0, 100.0, 40.0)
                             superview:self.middle];
    self.hiddenLeaf.hidden = YES;
    self.hiddenLeaf.backgroundColor = [UIColor blueColor];

    self.sibling = [self probeNamed:@"sibling" tag:6
                              frame:CGRectMake(30.0, 360.0, 200.0, 80.0)
                          superview:self.canvas];
    self.sibling.clipsToBounds = NO;
    self.sibling.backgroundColor = [UIColor cyanColor];

    self.unclipped = [self probeNamed:@"unclipped" tag:7
                                frame:CGRectMake(150.0, 20.0, 180.0, 100.0)
                            superview:self.sibling];
    self.unclipped.clipsToBounds = NO;
    self.unclipped.backgroundColor = [UIColor darkGrayColor];

    UILabel *leafLabel = [[UILabel alloc] initWithFrame:CGRectMake(5.0, 5.0, 90.0, 30.0)];
    leafLabel.accessibilityIdentifier = @"f2.leaf.label";
    leafLabel.text = @"Leaf";
    leafLabel.textColor = [UIColor whiteColor];
    [self.leaf addSubview:leafLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 500.0, 300.0, 30.0)];
    self.statusLabel.accessibilityIdentifier = @"f2.status";
    self.statusLabel.text = @"F2_PENDING";
    [self.canvas addSubview:self.statusLabel];

    self.orderLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 535.0, 300.0, 60.0)];
    self.orderLabel.accessibilityIdentifier = @"f2.order";
    self.orderLabel.numberOfLines = 0;
    self.orderLabel.font = [UIFont systemFontOfSize:8.0];
    self.orderLabel.text = @"";
    [self.canvas addSubview:self.orderLabel];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    F2Mark(@"viewWillAppear");
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    F2Mark(@"viewWillLayoutSubviews");
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    F2Mark(@"viewDidLayoutSubviews");
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    F2Mark(@"viewDidAppear");
    if (self.didRun) {
        return;
    }
    self.didRun = YES;

    [self logProperties];
    [self logWindowFrames];
    [self logConversions];
    [self runLayoutCycle];
    [self checkOrder];

    self.statusLabel.text = F2Failures == 0 ? @"F2_OK" : @"F2_FAIL";
    self.orderLabel.text = [F2Order componentsJoinedByString:@","];
    F2Write([NSString stringWithFormat:@"F2_ORDER=%@", self.orderLabel.text]);
    F2Write([NSString stringWithFormat:@"F2_SUMMARY checks=%lu failures=%lu",
             (unsigned long)F2Checks, (unsigned long)F2Failures]);
    F2Write(F2Failures == 0 ? @"F2_OK" : @"F2_FAIL");
}

- (void)logProbe:(F2ProbeView *)probe {
    CGAffineTransform transform = probe.transform;
    F2Write([NSString stringWithFormat:
             @"F2_PROP name=%@ tag=%ld bounds=%@ center=%@ transform=%@ alpha=%.2f hidden=%d clips=%d",
             probe.probeName, (long)probe.tag, F2Rect(probe.bounds), F2Point(probe.center),
             F2Transform(transform), probe.alpha, probe.hidden ? 1 : 0, probe.clipsToBounds ? 1 : 0]);
}

- (void)logProperties {
    for (F2ProbeView *probe in @[self.canvas, self.outer, self.middle, self.leaf,
                                 self.hiddenLeaf, self.sibling, self.unclipped]) {
        [self logProbe:probe];
    }

    CGAffineTransform outer = self.outer.transform;
    CGAffineTransform middle = self.middle.transform;
    CGAffineTransform leaf = self.leaf.transform;
    CGAffineTransform expectedOuter = CGAffineTransformMakeRotation(15.0 * M_PI / 180.0);
    CGAffineTransform expectedMiddle = CGAffineTransformScale(
        CGAffineTransformMakeRotation(-20.0 * M_PI / 180.0), 0.75, 0.75);
    CGAffineTransform expectedLeaf = CGAffineTransformMakeScale(1.25, 1.25);

    F2Check(@"outer_transform",
            F2Near(outer.a, expectedOuter.a) && F2Near(outer.b, expectedOuter.b)
                && F2Near(outer.c, expectedOuter.c) && F2Near(outer.d, expectedOuter.d)
                && F2Near(outer.tx, expectedOuter.tx) && F2Near(outer.ty, expectedOuter.ty),
            F2Transform(outer));
    F2Check(@"middle_transform",
            F2Near(middle.a, expectedMiddle.a) && F2Near(middle.b, expectedMiddle.b)
                && F2Near(middle.c, expectedMiddle.c) && F2Near(middle.d, expectedMiddle.d)
                && F2Near(middle.tx, expectedMiddle.tx) && F2Near(middle.ty, expectedMiddle.ty),
            F2Transform(middle));
    F2Check(@"leaf_transform",
            F2Near(leaf.a, expectedLeaf.a) && F2Near(leaf.b, expectedLeaf.b)
                && F2Near(leaf.c, expectedLeaf.c) && F2Near(leaf.d, expectedLeaf.d)
                && F2Near(leaf.tx, expectedLeaf.tx) && F2Near(leaf.ty, expectedLeaf.ty),
            F2Transform(leaf));
    F2Check(@"alpha_values", F2Near(self.outer.alpha, 0.8) && F2Near(self.middle.alpha, 0.6)
                 && F2Near(self.leaf.alpha, 0.5),
            [NSString stringWithFormat:@"outer=%.2f middle=%.2f leaf=%.2f",
             self.outer.alpha, self.middle.alpha, self.leaf.alpha]);
    F2Check(@"hidden_flags", self.hiddenLeaf.hidden && !self.leaf.hidden,
            [NSString stringWithFormat:@"hiddenLeaf=%d leaf=%d",
             self.hiddenLeaf.hidden ? 1 : 0, self.leaf.hidden ? 1 : 0]);
    F2Check(@"clip_flags", self.canvas.clipsToBounds && self.outer.clipsToBounds
                 && !self.sibling.clipsToBounds && !self.unclipped.clipsToBounds,
            [NSString stringWithFormat:@"canvas=%d outer=%d sibling=%d unclipped=%d",
             self.canvas.clipsToBounds ? 1 : 0, self.outer.clipsToBounds ? 1 : 0,
             self.sibling.clipsToBounds ? 1 : 0, self.unclipped.clipsToBounds ? 1 : 0]);
}

- (void)logWindowFrames {
    for (F2ProbeView *probe in @[self.canvas, self.outer, self.middle, self.leaf,
                                 self.hiddenLeaf, self.sibling, self.unclipped]) {
        CGRect windowRect = [probe convertRect:probe.bounds toView:nil];
        F2Write([NSString stringWithFormat:@"F2_WINDOWFRAME name=%@ rect=%@",
                 probe.probeName, F2Rect(windowRect)]);
    }
}

- (void)logConversions {
    CGPoint local = CGPointMake(10.0, 20.0);
    CGPoint inCanvas = [self.leaf convertPoint:local toView:self.canvas];
    CGPoint back = [self.canvas convertPoint:inCanvas toView:self.leaf];
    F2Write([NSString stringWithFormat:@"F2_CONVERT name=leaf_to_canvas point=%@ result=%@ back=%@",
             F2Point(local), F2Point(inCanvas), F2Point(back)]);
    F2Check(@"convert_leaf_canvas_roundtrip", F2Near(back.x, local.x) && F2Near(back.y, local.y),
            F2Point(back));

    CGPoint windowPoint = [self.leaf convertPoint:local toView:nil];
    CGPoint windowBack = [self.leaf convertPoint:windowPoint fromView:nil];
    F2Write([NSString stringWithFormat:@"F2_CONVERT name=leaf_to_window point=%@ result=%@ back=%@",
             F2Point(local), F2Point(windowPoint), F2Point(windowBack)]);
    F2Check(@"convert_leaf_window_roundtrip",
            F2Near(windowBack.x, local.x) && F2Near(windowBack.y, local.y),
            F2Point(windowBack));

    CGRect leafRectInCanvas = [self.canvas convertRect:self.leaf.bounds fromView:self.leaf];
    F2Write([NSString stringWithFormat:@"F2_CONVERTRECT name=leaf_bounds_in_canvas rect=%@",
             F2Rect(leafRectInCanvas)]);
    F2Check(@"convertrect_leaf_canvas_contains_center",
            CGRectContainsPoint(leafRectInCanvas, inCanvas), F2Rect(leafRectInCanvas));
}

- (void)runLayoutCycle {
    F2Mark(@"cycle:setNeedsLayout");
    [self.middle setNeedsLayout];
    F2Mark(@"cycle:layoutIfNeeded");
    [self.middle layoutIfNeeded];
}

- (void)checkOrder {
    NSUInteger didLoad = F2IndexOf(@"viewDidLoad");
    NSUInteger willAppear = F2IndexOf(@"viewWillAppear");
    NSUInteger willLayout = F2IndexOf(@"viewWillLayoutSubviews");
    NSUInteger didLayout = F2IndexOf(@"viewDidLayoutSubviews");
    NSUInteger didAppear = F2IndexOf(@"viewDidAppear");
    F2Check(@"order_lifecycle",
            didLoad < willAppear && willAppear < willLayout && willLayout < didLayout
                && didLayout < didAppear,
            [NSString stringWithFormat:@"%lu,%lu,%lu,%lu,%lu",
             (unsigned long)didLoad, (unsigned long)willAppear, (unsigned long)willLayout,
             (unsigned long)didLayout, (unsigned long)didAppear]);

    for (NSString *name in @[@"canvas", @"outer", @"middle", @"leaf",
                             @"hiddenLeaf", @"sibling", @"unclipped"]) {
        NSString *step = [@"layout:" stringByAppendingString:name];
        F2Check([@"order_has_" stringByAppendingString:name],
                F2IndexOf(step) != NSNotFound,
                [NSString stringWithFormat:@"index=%lu count=%lu",
                 (unsigned long)F2IndexOf(step),
                 (unsigned long)[F2Order count]]);
    }

    NSUInteger middleLayouts = 0;
    for (NSString *step in F2Order) {
        if ([step isEqualToString:@"layout:middle"]) {
            middleLayouts += 1;
        }
    }
    F2Check(@"layout_cycle_runs_middle_twice", middleLayouts >= 2,
            [NSString stringWithFormat:@"count=%lu", (unsigned long)middleLayouts]);
    F2Check(@"layout_parent_before_child",
            F2IndexOf(@"layout:canvas") < F2IndexOf(@"layout:outer")
                && F2IndexOf(@"layout:outer") < F2IndexOf(@"layout:middle")
                && F2IndexOf(@"layout:middle") < F2IndexOf(@"layout:leaf"),
            [NSString stringWithFormat:@"%lu,%lu,%lu,%lu",
             (unsigned long)F2IndexOf(@"layout:canvas"), (unsigned long)F2IndexOf(@"layout:outer"),
             (unsigned long)F2IndexOf(@"layout:middle"), (unsigned long)F2IndexOf(@"layout:leaf")]);
}

@end
