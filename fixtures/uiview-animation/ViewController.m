#import "ViewController.h"
@import QuartzCore;
#include <stdio.h>

@interface ViewController ()
@property(nonatomic, strong) UIView *square;
@property(nonatomic, strong) UILabel *status;
@property(nonatomic, strong) CADisplayLink *link;
@property(nonatomic, copy) NSString *phase;
@property(nonatomic) CFTimeInterval phaseStart;
@property(nonatomic) NSInteger bucket;
@end

@implementation ViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    self.square = [[UIView alloc] initWithFrame:CGRectMake(40, 140, 120, 120)];
    self.square.backgroundColor = UIColor.blueColor;
    [self.view addSubview:self.square];
    self.status = [[UILabel alloc] initWithFrame:CGRectMake(30, 300, 330, 40)];
    self.status.accessibilityIdentifier = @"uva.status";
    [self.view addSubview:self.status];
    NSArray *titles = @[@"Linear", @"Spring", @"Transition"];
    NSArray *ids = @[@"uva.linear", @"uva.spring", @"uva.transition"];
    SEL actions[] = {@selector(linear:), @selector(spring:), @selector(transition:)};
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(30, 360 + i * 60, 200, 44);
        [button setTitle:titles[i] forState:UIControlStateNormal];
        button.accessibilityIdentifier = ids[i];
        [button addTarget:self action:actions[i] forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:button];
    }
    self.phase = @"";
    self.bucket = -1;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    printf("UVA_READY\n");
}

- (void)begin:(NSString *)phase {
    self.phase = phase;
    self.phaseStart = CACurrentMediaTime();
    self.bucket = -1;
    printf("UVA_START phase=%s\n", phase.UTF8String);
}

- (void)tick:(CADisplayLink *)link {
    if (self.phase.length == 0) return;
    CFTimeInterval elapsed = CACurrentMediaTime() - self.phaseStart;
    if (elapsed >= 1.5) {
        printf("UVA_GRID_END phase=%s samples=%ld\n",
               self.phase.UTF8String, (long)(self.bucket + 1));
        self.phase = @"";
        return;
    }
    NSInteger bucket = (NSInteger)(elapsed * 10.0);
    if (bucket == self.bucket) return;
    self.bucket = bucket;
    CALayer *presented = self.square.layer.presentationLayer;
    CGFloat presentedAlpha = presented ? presented.opacity : -1.0;
    printf("UVA_SAMPLE phase=%s t=%.3f model_alpha=%.3f layer_alpha=%.3f presented_alpha=%.3f\n",
           self.phase.UTF8String, elapsed, self.square.alpha, self.square.layer.opacity,
           presentedAlpha);
}

- (void)linear:(id)sender {
    [self begin:@"linear"];
    [UIView animateWithDuration:2.0 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{
        self.square.alpha = 0.25;
        self.square.frame = CGRectMake(220, 140, 120, 120);
    } completion:^(BOOL finished) {
        printf("UVA_END phase=linear finished=%d\n", finished);
    }];
}

- (void)spring:(id)sender {
    [self begin:@"spring"];
    [UIView animateWithDuration:2.0 delay:0 usingSpringWithDamping:0.45 initialSpringVelocity:0.8
                        options:0 animations:^{
        self.square.alpha = 0.8;
        self.square.frame = CGRectMake(40, 140, 180, 60);
    } completion:^(BOOL finished) {
        printf("UVA_END phase=spring finished=%d\n", finished);
    }];
}

- (void)transition:(id)sender {
    [self begin:@"transition"];
    [UIView transitionWithView:self.square duration:2.0 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{
        self.square.alpha = 0.35;
    } completion:^(BOOL finished) {
        printf("UVA_END phase=transition finished=%d\n", finished);
    }];
}
@end
