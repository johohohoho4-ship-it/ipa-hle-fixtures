#import "ViewController.h"
#import <QuartzCore/QuartzCore.h>
#include <stdio.h>

typedef struct {
    const char *name;
    CGSize contentSize;
    UIEdgeInsets inset;
    CGPoint initialOffset;
    BOOL fast, bounces, alwaysVertical, alwaysHorizontal;
} Profile;

static const Profile profiles[] = {
    {"normal", {240, 2400}, {0, 0, 0, 0}, {0, 600}, NO, NO, NO, NO},
    {"fast", {240, 2400}, {0, 0, 0, 0}, {0, 600}, YES, NO, NO, NO},
    {"clamp", {240, 600}, {0, 0, 0, 0}, {0, 165}, NO, NO, NO, NO},
    {"bounce", {240, 600}, {0, 0, 0, 0}, {0, 165}, NO, YES, NO, NO},
    {"short-y", {100, 100}, {16, 0, 0, 0}, {0, -16}, NO, YES, YES, NO},
    {"short-x", {100, 100}, {0, 12, 0, 0}, {-12, 0}, NO, YES, NO, YES},
    {"short-locked", {100, 100}, {16, 0, 0, 0}, {0, -16}, NO, YES, NO, NO},
    {"short-disabled", {100, 100}, {16, 0, 0, 0}, {0, -16}, NO, NO, YES, NO},
};
static const NSInteger profileCount = sizeof(profiles) / sizeof(profiles[0]);

@interface ViewController () <UIScrollViewDelegate>
@property(nonatomic, strong) UIScrollView *scroll;
@property(nonatomic, strong) UILabel *status;
@property(nonatomic, strong) CADisplayLink *displayLink;
@property(nonatomic) NSInteger index;
@property(nonatomic) CFTimeInterval epoch;
@end

@implementation ViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    self.index = -1;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(40, 140, 240, 280)];
    self.scroll.backgroundColor = UIColor.grayColor;
    self.scroll.accessibilityIdentifier = @"physics.viewport";
    self.scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.scroll.panGestureRecognizer addTarget:self action:@selector(panned:)];
    for (NSInteger row = 0; row < 16; row++) {
        UIView *marker = [[UIView alloc] initWithFrame:CGRectMake(0, 150 * row, 100, 90)];
        marker.backgroundColor = row % 2 ? UIColor.blueColor : UIColor.greenColor;
        [self.scroll addSubview:marker];
    }
    [self.view addSubview:self.scroll];

    [self addButton:@"Next profile" identifier:@"physics.next" x:25 action:@selector(advance:)];
    [self addButton:@"Record idle" identifier:@"physics.finish" x:165 action:@selector(finish:)];
    self.status = [[UILabel alloc] initWithFrame:CGRectMake(25, 495, 340, 44)];
    self.status.text = @"F9 ready";
    self.status.accessibilityIdentifier = @"physics.status";
    [self.view addSubview:self.status];
}

- (void)addButton:(NSString *)title identifier:(NSString *)identifier x:(CGFloat)x action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = CGRectMake(x, 440, 130, 44);
    button.accessibilityIdentifier = identifier;
    [button setTitle:title forState:UIControlStateNormal];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];
}

- (NSString *)statusText:(NSString *)phase {
    return [NSString stringWithFormat:@"F9 %@ %s", phase, profiles[self.index].name];
}

- (void)advance:(UIButton *)sender {
    if (self.index + 1 >= profileCount || self.scroll.tracking || self.scroll.decelerating) return;
    [self.displayLink invalidate];
    self.displayLink = nil;
    Profile profile = profiles[++self.index];
    UIScrollView *scroll = self.scroll;
    scroll.delegate = nil;
    scroll.contentSize = profile.contentSize;
    scroll.contentInset = profile.inset;
    scroll.bounces = profile.bounces;
    scroll.alwaysBounceVertical = profile.alwaysVertical;
    scroll.alwaysBounceHorizontal = profile.alwaysHorizontal;
    scroll.decelerationRate = profile.fast ? UIScrollViewDecelerationRateFast : UIScrollViewDecelerationRateNormal;
    scroll.contentOffset = profile.initialOffset;
    self.epoch = CACurrentMediaTime();
    scroll.delegate = self;
    CGSize viewport = scroll.bounds.size;
    UIEdgeInsets inset = scroll.adjustedContentInset;
    printf("F9_CONFIG case=%s rate=%.9f bounces=%d alwaysY=%d alwaysX=%d viewport=%.6f,%.6f "
           "content=%.6f,%.6f inset=%.6f,%.6f,%.6f,%.6f\n",
           profile.name, (double)scroll.decelerationRate, scroll.bounces, scroll.alwaysBounceVertical,
           scroll.alwaysBounceHorizontal, viewport.width, viewport.height, scroll.contentSize.width,
           scroll.contentSize.height, inset.top, inset.left, inset.bottom, inset.right);
    [self report:"ready" at:self.epoch];
    self.status.text = [self statusText:@"ready"];
}

- (void)report:(const char *)phase at:(CFTimeInterval)time {
    UIScrollView *scroll = self.scroll;
    CGPoint offset = scroll.contentOffset;
    printf("F9_OFFSET case=%s phase=%s t=%.6f offset=%.6f,%.6f tracking=%d dragging=%d decelerating=%d\n",
           profiles[self.index].name, phase, time - self.epoch, offset.x, offset.y,
           scroll.tracking, scroll.dragging, scroll.decelerating);
}

- (void)panned:(UIPanGestureRecognizer *)pan {
    if (self.index < 0) return;
    CGPoint point = [pan locationInView:nil];
    CGPoint translation = [pan translationInView:nil];
    CGPoint velocity = [pan velocityInView:nil];
    printf("F9_PAN case=%s t=%.6f state=%ld touches=%lu point=%.6f,%.6f translation=%.6f,%.6f velocity=%.6f,%.6f\n",
           profiles[self.index].name, CACurrentMediaTime() - self.epoch, (long)pan.state,
           (unsigned long)pan.numberOfTouches, point.x, point.y, translation.x, translation.y,
           velocity.x, velocity.y);
}

- (void)frame:(CADisplayLink *)link {
    [self report:"frame" at:link.timestamp];
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    [self report:"begin-drag" at:CACurrentMediaTime()];
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(frame:)];
    [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    [self report:"did-scroll" at:CACurrentMediaTime()];
}

- (void)scrollViewWillEndDragging:(UIScrollView *)scrollView withVelocity:(CGPoint)velocity
            targetContentOffset:(inout CGPoint *)target {
    printf("F9_RELEASE case=%s t=%.6f velocity=%.6f,%.6f target=%.6f,%.6f\n",
           profiles[self.index].name, CACurrentMediaTime() - self.epoch,
           velocity.x, velocity.y, target->x, target->y);
    [self report:"will-end-drag" at:CACurrentMediaTime()];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
    [self report:decelerate ? "end-drag-coast" : "end-drag-idle" at:CACurrentMediaTime()];
    if (!decelerate) [self settled];
}

- (void)scrollViewWillBeginDecelerating:(UIScrollView *)scrollView {
    [self report:"begin-coast" at:CACurrentMediaTime()];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self report:"end-coast" at:CACurrentMediaTime()];
    [self settled];
}

- (void)settled {
    [self.displayLink invalidate];
    self.displayLink = nil;
    self.status.text = [self statusText:@"settled"];
}

- (void)finish:(UIButton *)sender {
    if (self.index < 0 || self.scroll.tracking || self.scroll.dragging || self.scroll.decelerating) return;
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self report:"idle" at:CACurrentMediaTime()];
    self.status.text = [self statusText:@"done"];
    if (self.index == profileCount - 1) printf("F9_DONE profiles=%ld\n", (long)profileCount);
}
@end
