#import "ViewController.h"
@import QuartzCore;
#include <stdio.h>

@interface ViewController ()
@property(nonatomic, strong) NSArray<UIView *> *probes;
@property(nonatomic, strong) UIView *square;
@property(nonatomic, strong) UIView *resumeView;
@property(nonatomic, strong) CADisplayLink *link;
@property(nonatomic, strong) UIViewPropertyAnimator *animator;
@property(nonatomic) BOOL armLinear;
@property(nonatomic) BOOL linearActive;
@property(nonatomic) BOOL resumeActive;
@property(nonatomic) CFTimeInterval linearStart;
@property(nonatomic) CFTimeInterval resumeStart;
@end

@implementation ViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    NSMutableArray *probes = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        UIView *probe = [[UIView alloc] initWithFrame:CGRectMake(30 + 70 * i, 98, 50, 20)];
        probe.backgroundColor = UIColor.blueColor;
        [self.view addSubview:probe];
        [probes addObject:probe];
    }
    self.probes = probes;

    self.square = [[UIView alloc] initWithFrame:CGRectMake(40, 150, 100, 100)];
    self.square.backgroundColor = UIColor.redColor;
    [self.view addSubview:self.square];
    self.resumeView = [[UIView alloc] initWithFrame:CGRectMake(180, 150, 100, 100)];
    self.resumeView.backgroundColor = UIColor.blueColor;
    [self.view addSubview:self.resumeView];
    NSArray *titles = @[@"Measure onset", @"Measure resume", @"Measure cross-dissolve"];
    NSArray *ids = @[@"rest.onset", @"rest.resume", @"rest.transition"];
    SEL actions[] = {@selector(startLinear:), @selector(startResume:), @selector(startTransition:)};
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(30, 300 + 58 * i, 250, 44);
        [button setTitle:titles[i] forState:UIControlStateNormal];
        button.accessibilityIdentifier = ids[i];
        [button addTarget:self action:actions[i] forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:button];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    printf("UVAR_READY\n");
}

- (void)startLinear:(id)sender {
    self.armLinear = YES;
}

- (void)beginLinear:(NSInteger)index {
    UIView *view = self.probes[index];
    CFTimeInterval when = CACurrentMediaTime();
    if (index == 0) self.linearStart = when;
    printf("UVAR_ONSET begin=%ld t=%.6f\n", (long)index, when - self.linearStart);
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{
        view.alpha = 0.2;
    } completion:^(BOOL finished) {
        printf("UVAR_ONSET end=%ld finished=%d\n", (long)index, finished);
    }];
}

- (void)resumeSample:(const char *)phase {
    CALayer *layer = self.resumeView.layer.presentationLayer;
    printf("UVAR_RESUME phase=%s t=%.6f fraction=%.4f model=%.4f presented=%.4f\n",
           phase, CACurrentMediaTime() - self.resumeStart, self.animator.fractionComplete,
           self.resumeView.alpha, layer ? layer.opacity : -1.0);
}

- (void)tick:(CADisplayLink *)link {
    if (self.armLinear) {
        self.armLinear = NO;
        self.linearActive = YES;
        [self beginLinear:0];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            [self beginLinear:1];
        });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 12 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            [self beginLinear:2];
        });
    }
    CFTimeInterval now = CACurrentMediaTime();
    if (self.linearActive) {
        if (now - self.linearStart > 0.28) {
            self.linearActive = NO;
        } else {
            printf("UVAR_ONSET tick t=%.6f display=%.6f target=%.6f",
                   now - self.linearStart, link.timestamp - self.linearStart,
                   link.targetTimestamp - self.linearStart);
            for (UIView *view in self.probes) {
                CALayer *layer = view.layer.presentationLayer;
                printf(" %.5f", layer ? layer.opacity : -1.0);
            }
            printf("\n");
        }
    }
    if (self.resumeActive) {
        if (now - self.resumeStart > 0.88) self.resumeActive = NO;
        else [self resumeSample:"tick"];
    }
}

- (void)startResume:(id)sender {
    self.resumeStart = CACurrentMediaTime();
    self.animator = [[UIViewPropertyAnimator alloc] initWithDuration:0.8 curve:UIViewAnimationCurveLinear animations:^{
        self.resumeView.alpha = 0.2;
    }];
    [self resumeSample:"init"];
    [self.animator pauseAnimation];
    self.animator.fractionComplete = 0.375;
    [self resumeSample:"seek"];
    self.resumeActive = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        [self resumeSample:"before"];
        [self.animator startAnimation];
        [self resumeSample:"after"];
    });
}

- (void)startTransition:(id)sender {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        CFTimeInterval start = CACurrentMediaTime();
        printf("UVAR_TRANSITION begin wall=%.6f\n", NSDate.date.timeIntervalSince1970);
        [UIView transitionWithView:self.square duration:6.0 options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ self.square.backgroundColor = UIColor.blueColor; }
                        completion:^(BOOL finished) {
            printf("UVAR_TRANSITION end finished=%d t=%.4f\n", finished, CACurrentMediaTime() - start);
        }];
    });
}
@end
